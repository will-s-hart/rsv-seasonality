#!/usr/bin/env python3
import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
import json
from pathlib import Path
import sys
import tomllib
sys.dont_write_bytecode = True
if not __debug__:
    raise RuntimeError("Verification requires assertions; run Python without -O")

import numpy as np
import scipy
from scipy.special import betaln, gammaln

parser = argparse.ArgumentParser(description='Independently replay the native daily dynamics and training profile scores.')
parser.add_argument('bundle', type=Path)
parser.add_argument('weather', type=Path)
parser.add_argument('directory', type=Path)
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
directory = args.directory
sys.path.insert(0, str(root / 'scripts'))
from verify_pilot_training_keys import verify_training_keys

def rows(path):
    with path.open() as stream:
        return list(csv.DictReader(stream))

def digest(path):
    return sha256(path.read_bytes()).hexdigest()

with (directory / 'run.toml').open('rb') as stream:
    run = tomllib.load(stream)
bundle = args.bundle
weather_path = args.weather
assert digest(bundle / 'weekly.csv') == run['weekly_sha256']
assert digest(weather_path) == run['weather_sha256']
assert digest(root / 'scripts/pilot_training_profile.jl') == run['script_sha256']
assert digest(root / 'environments/pilot-profile/Manifest.toml') == run['environment_sha256']
for name, expected in run['source_sha256'].items():
    assert digest(root / 'src' / name) == expected
for name, expected in run['output_sha256'].items():
    assert digest(directory / name) == expected

key_receipt = verify_training_keys(bundle, directory / 'training-keys.csv', run['screen'], run['weekly_sha256'],
                                   target='none', include_denominators=True)
weather = {(r['location_id'], date.fromisoformat(r['date'])):
           (float(r['temperature_c']), float(r['specific_humidity_g_kg'])) for r in rows(weather_path)}
observations = rows(directory / 'training-observations.csv')
expected_weeks = key_receipt['training_weeks_by_target']['none']
expected_pcr = sum(r['denominator_kind'] == 'reported_tests' for r in observations)
assert len(observations) == expected_weeks
assert all(r['strict_period'] == 'train' and '2013-01-01' <= r['week_start'] <= r['week_end'] <= '2016-12-31'
           for r in observations)
ids = ('JP-01', 'JP-47', 'hhs1', 'hhs5')
calendar = [date(2013,1,1) + timedelta(days=i) for i in range(1461)]
reference = np.array([weather[loc,d] for loc in ids for d in calendar])
centre = reference.mean(axis=0)
scale = reference.std(axis=0)
np.testing.assert_allclose(centre, run['weather_mean'], atol=1e-13)
np.testing.assert_allclose(scale, run['weather_sd'], atol=1e-13)
directions = np.array(((1.,0.),(.5,.5)))
feature_centre = np.tanh(((reference-centre)/scale) @ directions.T).mean(axis=0)
series = {}
g,h = np.array(run['generation_mass']),np.array(run['recovery_mass'])
survival = np.cumsum(h[::-1])[::-1]
for loc in ids:
    demographic_path = bundle / 'demography' / (loc + '.csv')
    assert digest(demographic_path) == run['demography_sha256'][loc]
    demographic = rows(demographic_path)
    start,end = date.fromisoformat(run['propagation_start'][loc]),date.fromisoformat(run['propagation_end'][loc])
    days = [start + timedelta(days=i) for i in range((end-start).days+1)]
    n = np.array([float(r['population']) for r in demographic[:len(days)+1]])
    births = np.array([float(r['births']) for r in demographic[:len(days)]])
    values = np.array([weather[loc,d-timedelta(days=run['lag_days'])] for d in days])
    features = np.tanh(((values-centre)/scale) @ directions.T) - feature_centre
    kept = [r for r in observations if r['location_id'] == loc]
    series[loc] = n,births,features,kept

def simulate(loc, weights, nuisance):
    n,births,features,weeks = series[loc]
    p=run['prehistory_days']
    history=np.zeros(p+len(births))
    history[:p]=float(nuisance['daily_history_fraction'])*n[0]
    infected=np.dot(survival,history[p-1:p-1-len(h):-1])
    susceptible=float(nuisance['susceptible_fraction'])*n[0]
    recovered=n[0]-infected-susceptible
    assert recovered >= 0
    np.testing.assert_allclose(susceptible/n[0],float(nuisance['susceptible_share_of_uninfected'])*(1-infected/n[0]),atol=1e-13)
    climate_weights=weights[[0,1]] if loc.startswith('JP-') else weights[[0,2]]
    reproduction=np.exp(float(nuisance['log_intercept']) + features @ climate_weights)
    daily=np.empty(len(births))
    delay=np.array(run['japan_delay_mass'] if loc.startswith('JP-') else run['us_delay_mass'])
    waning=-np.expm1(-1/run['immunity_time_days'])
    scale=float(nuisance['reporting_scale'])
    maximum_balance=0.
    for t in range(len(births)):
        position=p+t
        past=history[position-1:position-1-len(h):-1]
        pressure=np.dot(g,past[:len(g)])+run['importation_daily_fraction']*n[0]
        recoveries=np.dot(h,past)
        new=-susceptible*np.expm1(-reproduction[t]*pressure/n[t])
        waned=waning*recovered
        s,r=susceptible-new+waned,recovered+recoveries-waned
        remaining=1-(n[t]+births[t]-n[t+1])/(s+r)
        susceptible=s*remaining+births[t]
        recovered=r*remaining
        infected+=new-recoveries
        history[position]=new
        daily[t]=scale*np.dot(delay,history[position:position-len(delay):-1])
        maximum_balance=max(maximum_balance,abs(susceptible+recovered+infected-n[t+1])/n[t+1])
    means=np.array([daily[int(w['first_model_day'])-1:int(w['last_model_day'])].sum() for w in weeks])
    return means,maximum_balance

profiles=rows(directory/'profiles.csv')
parameters=rows(directory/'parameters.csv')
maxima={'relative_expected_reports':0.,'absolute_log_mass':0.,'absolute_total_score':0.,'population_balance':0.}
comparisons=[]
for profile in profiles:
    path,index,law=profile['path'],profile['index'],profile['law']
    label=f'{path}-{index}-{law}'
    parameters_here={r['location_id']:r for r in parameters if (r['path'],r['index'],r['law'])==(path,index,law)}
    weights=np.array([float(profile[k]) for k in ('temperature','japan_joint','us_joint')])
    constraint=np.array(run['weak_direction']) if path=='weak' else np.array([0.,-1.,1.])
    assert abs(np.dot(weights,constraint)-float(profile['coordinate']))<1e-8
    kappa=float(profile['concentration'])
    emitted=rows(directory/(label+'-reports.csv'))
    emitted_by_key={(r['location_id'],r['week_start'],r['week_end']):r for r in emitted}
    assert len(emitted_by_key)==len(emitted)==expected_weeks
    reconstructed=[]
    regional={}
    for loc in ids:
        means,balance=simulate(loc,weights,parameters_here[loc])
        maxima['population_balance']=max(maxima['population_balance'],balance)
        _,_,_,weeks=series[loc]
        scores=[]
        for mean,w in zip(means,weeks):
            key=loc,w['week_start'],w['week_end']
            r=emitted_by_key.pop(key)
            assert (r['count'],r['denominator'])==(w['count'],w['denominator'])
            rel=abs(mean-float(r['expected_reports']))/max(mean,1e-30)
            maxima['relative_expected_reports']=max(maxima['relative_expected_reports'],rel)
            assert rel<2e-8,(label,key,mean,r['expected_reports'])
            y=int(w['count'])
            if loc.startswith('JP-'):
                phi=run['japan_nb2_shape']
                mass=gammaln(y+phi)-gammaln(phi)-gammaln(y+1)+phi*np.log(phi/(phi+mean))+y*np.log(mean/(phi+mean))
            else:
                n=int(w['denominator'])
                probability=mean/(mean+n)
                mass=gammaln(n+1)-gammaln(y+1)-gammaln(n-y+1)
                if np.isfinite(kappa):
                    mass+=betaln(y+probability*kappa,n-y+(1-probability)*kappa)-betaln(probability*kappa,(1-probability)*kappa)
                else:
                    mass+=y*np.log(probability)+(n-y)*np.log1p(-probability)
            err=abs(mass-float(r['log_mass']))
            maxima['absolute_log_mass']=max(maxima['absolute_log_mass'],err)
            assert err<2e-6,(label,key,err)
            scores.append(float(mass))
        regional[loc]=sum(scores)
        reconstructed.extend(scores)
    assert not emitted_by_key
    discrepancy=abs(sum(reconstructed)-float(profile['exact_loglikelihood']))
    maxima['absolute_total_score']=max(maxima['absolute_total_score'],discrepancy)
    assert discrepancy<1e-4
    # The PCR-only emitted contract uses exactly the same native intervals.
    pcr=rows(directory/(label+'-weekly.csv'))
    assert len(pcr)==expected_pcr and len({(r['location_id'],r['week_start'],r['week_end']) for r in pcr})==expected_pcr
    for r in pcr:
        full=next(e for e in emitted if (e['location_id'],e['week_start'],e['week_end'])==(r['location_id'],r['week_start'],r['week_end']))
        assert r['log_mass']==full['log_mass'] and r['reported_positives']==full['count'] and r['reported_tests']==full['denominator']
        np.testing.assert_allclose(float(r['probability']),float(full['expected_reports'])/(float(full['expected_reports'])+int(full['denominator'])),atol=1e-14)
    comparisons.append({'path':path,'index':int(index),'law':law,'scores_by_location':regional})

for path in ('weak','country'):
    selected=[r for r in profiles if r['path']==path]
    by_index={}
    for r in selected:
        by_index.setdefault(r['index'],{})[r['law']]=float(r['exact_loglikelihood'])
    assert all(v['beta_binomial']>=v['binomial']-1e-5 for v in by_index.values())
    assert max(v['binomial'] for v in by_index.values())<=run['binomial_origin_score']+1e-3

receipt={'run_commit':run['commit'],'run_toml_sha256':digest(directory/'run.toml'),
         'profiles':len(profiles),'checked_weekly_predictions':expected_weeks*len(profiles),
         'maximum_discrepancies':maxima,'training_key_receipt':key_receipt,
         'profile_location_scores':comparisons,'numpy':np.__version__,'scipy':scipy.__version__,
         'verifier_sha256':digest(Path(__file__))}
(directory/'independent-check.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps({k:v for k,v in receipt.items() if k!='profile_location_scores'},indent=2))
