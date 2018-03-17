# -*- coding: utf-8 -*-
"""
Created on Tue Mar 13 19:58:34 2018

@author: druee
"""
import logging
import numbers
import numpy as np
import pandas as pd

import ecutils as ec

# ----------------------------------------------------------------
#
# get a configuration value from the QC group and test if it's a number
#
def getconf(conf,par):
  #nam='.'.join([ec.qc_prefix,par])
  nam=ec.qc_prefix+par
  try:
    val=conf[nam]
  except KeyError:
    logging.error('missing token in configuration: {:s}'.format(nam))
    raise KeyError
  if not isinstance(val, numbers.Number):
    try:
      val=float(val)
    except ValueError:
      logging.error('non-numeric value of configuration token {:s}'.format(nam))
      raise ValueError
  return val

# ----------------------------------------------------------------
#
# quality check
# check absolute limits of wind, temperture and gas composition
#
def limit(conf,dat):

  logging.insane('qc.limit')
  pn=['limu','limw','limtl','limth','limql','limqh','limcl','limch']
  pv={x:getconf(conf,x) for x in pn}
  
  flags={ '_'.join([ec.val[x],'lim']):0 for x in ec.metvar }
  
  dat['uh'] = np.sqrt( np.square(dat['ux']) + np.square(dat['uy']) )
  if np.amax(dat['uh']) > pv['limu'] :
    flags['ux']=2
    flags['uy']=2
    logging.debug('[limit] |v| > {:f} m/s'.format(pv['limu']))

  if np.amax(np.absolute(dat['uz'])) > pv['limw']:
    flags['uz']=2
    logging.debug('[limit] |w| > {:f} m/s'.format(pv['limw']))

  for tv in ['ts','tcoup']:
    if (np.amin(np.absolute(dat[tv])) < pv['limtl'] or
        np.amax(np.absolute(dat[tv])) > pv['limth'] ):
      flags[tv]=2
      logging.debug('[limit] {:s} outside [{:f},{:f}] C'.format(ec.stem[tv],pv['limtl'],pv['limtu']))

  if (np.amin(np.absolute(dat['qec'])) < pv['limql'] or
      np.amax(np.absolute(dat['qec'])) > pv['limqh'] ):
    flags['h2o']=2
    logging.debug('[limit] q outside [{:f},{:f}] g/kg'.format(pv['limql'],pv['limqh']))

  if (np.amin(np.absolute(dat['ppm'])) < pv['limcl'] or
      np.amax(np.absolute(dat['ppm'])) > pv['limch'] ):
    flags['h2o']=2
    logging.debug('[limit] q outside [{:f},{:f}] umol/mol'.format(pv['limcl'],pv['limch']))

  return flags
  
# ----------------------------------------------------------------
#
# quality check
# remove spikes from values series, after Vickers & Mahrt (1997)
#
def vmspike (conf,dat,dt):
  logging.insane('vmspike')

  flags={ '_'.join([ec.val[x],'spk']):0 for x in ec.metvar }

  n=len(dat.index)
  l1=getconf(conf,'L1')
  wid=int(l1/dt)
  limit=getconf(conf,'spth')
  inc=getconf(conf,'spin')
  cons=getconf(conf,'spco')
  crit=getconf(conf,'spcr')
  fill=getconf(conf,'spfill')

  for v in ec.metvar:
    logging.debug ('spk: despiking {:s}'.format(v))
    key='_'.join([ec.val[v],'spk'])
    nospike=len(dat.index)
    # max. 10 Iterations
    for it in range(1,11):
      if not (nospike > 0):
        # stop iteration, if no spikes lest
        break
      logging.insane ('starting iteration #{:d}'.format(it))
      # increase thresh. with iteration
      nospike = 0
      trfac = (limit+inc*float(it))
      # cycle through values, initialize fast variance
      mean=pd.Series(pd.rolling_mean(dat[v],wid,center=True)
                     ).interpolate(limit=wid/2,limit_direction='both')
      stdv=pd.Series(pd.rolling_std(dat[v],wid,center=True)
                     ).interpolate(limit=wid/2,limit_direction='both')
      # flag values
      thresh = trfac*stdv
      spike=(np.abs(dat[v]-mean) > thresh)*1 # True -> 1, False -> 0
      # count number of consecutive ouliers
      concnt = 0
      for i in range(len(spike)):
        if spike[i] > 0:
          concnt = concnt+1
          spike[(i-concnt+1):i+1]=concnt
        else:
          concnt=0
  
      # remove short sequences of outliers as spikes
      mask=(spike > 0) & (spike < cons)
      
      # store original nan values
      orgnan=dat[v].isnull()
      # remove spike values
      dat.loc[mask,v]=np.nan
      # fill, if desired:
      if fill != 0:
        # replace spikes values by nan ant interpolate gaps
        dat[v]=dat[v].interpolate(method='linear')
        # restore original nan values
        dat.loc[orgnan,v]=np.nan
      # count spikes left and removed
      removed=sum(mask==True)
      nospike=sum(spike>0) - removed
      frac=float(removed)/float(n)
      logging.insane('iteration #{:d} spikes removed: {:d}'.format(it,removed))

    if (removed > int(float(n)*crit)):
      flags[key] = 1
      logging.debug('[vmspike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (nospike > 0):
      flags[key] = 2
      logging.normal('not all {:s} spikes removed'.format(v))

  return flags,dat


# ----------------------------------------------------------------
#
# quality check
# Spike detection based on change rate
#       returns despiked data
#
def ratespike (conf,dat):
  logging.insane('ratepike')

  flags={ '_'.join([ec.val[x],'chr']):0 for x in ec.metvar }

  n=len(dat.index)
  fill=getconf(conf,'spfill')
  mrate={}
  mrate['ux']=getconf(conf,'chr_u')
  mrate['uy']=getconf(conf,'chr_u')
  mrate['uz']=getconf(conf,'chr_w')
  mrate['ts']=getconf(conf,'chr_t')
  mrate['tcoup']=getconf(conf,'chr_t')
  mrate['h2o']=getconf(conf,'chrh2o')
  mrate['co2']=getconf(conf,'chrco2')
  mrate['pres']=np.nan
  mxfrac=getconf(conf,'chrcr')

  #
  # find spikes
  # C. Rebmann: only value after jump is spike
  # -> remove if forward difference too large
  #
  # for each variable expicitly:
  for v in ec.metvar:
    logging.debug ('chr: despiking {:s}'.format(v))
    key='_'.join([ec.val[v],'chr'])
    # rate = forward difference (dfault axis= alon cloumns)
    rate=dat[v].diff().shift(-1)
    # mask : True where mrate is exceeded
    spike=(rate>mrate[v])
    # count values
    nspike=sum(spike)
    logging.insane(('[ratespike] max {:s} rate found: {:f}'+
                   '(limit: {:f})').format(v,rate.max(),mrate[v]))
    #
    # remove spikes
    #
    # store original nan values
    orgnan=dat[v].isnull()
    # remove spike values
    dat.loc[spike,v]=np.nan
    # fill, if desired:
    if fill != 0:
      # replace spikes values by nan ant interpolate gaps
      dat[v]=dat[v].interpolate(method='linear')
      # restore original nan values
      dat.loc[orgnan,v]=np.nan

    # count spikes again:
    rate=dat[v].diff().shift(-1)
    remain=sum((rate>mrate[v]))
    frac=float(nspike)/float(n)
    if (frac > mxfrac):
      flags[key] = 1
      logging.debug('[ratespike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    else:
      logging.insane('[ratespike] {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (remain > 0):
      flags[key] = 2
      logging.normal('[ratespike]  not all spikes removed')

  return flags,dat

# ----------------------------------------------------------------
#
# quality check
# Spike detection based on MAD (median absolute deviation)
# based on the whole record (1 stdv approx 1.48 * 1 mad)
# returns despiked data
#
def derive(v,o):
  # calculate derivative if desired
  if o==0:
    # no derivative
    d=v
  elif o==1:
    # 1st derivative (centered differences)
    d=v.diff(periods=2).shift(-1)
  elif o==2:
    # 2nd derivative (centered differences)
    d=v.diff(periods=2).shift(-1).diff(periods=2).shift(-1)
  else:
    logging.warning('[madspike] illegal derivative {:d}; skipping test'.format(o))
    d=v*np.nan
  return d
  
def madspike(conf,dat):
  logging.insane('madspike')

  flags={ '_'.join([ec.val[x],'chr']):0 for x in ec.metvar }

  n=len(dat.index)
  fill=getconf(conf,'spfill')
  mader=getconf(conf,'mader')
  madth=getconf(conf,'madth')
  madcr=getconf(conf,'madcr')


    
  
  # for each variable expicitly:
  for v in ec.metvar:
    logging.debug ('mad: despiking {:s}'.format(v))
    key='_'.join([ec.val[v],'mad'])
    # derive, if wanted
    der=derive(dat[v],mader)
    # calculate mad (along columns)
    med=der.median(skipna=True)
    mad=der.mad(skipna=True)
    # find spikes
    spike=(np.abs(der-med)/mad > madth)
    nspike=sum(spike)
    #
    # remove spikes:
    # store original nan values
    orgnan=dat[v].isnull()
    # remove spike values
    dat.loc[spike,v]=np.nan
    # fill, if desired:
    if fill != 0:
      # replace spikes values by nan ant interpolate gaps
      dat[v]=dat[v].interpolate(method='linear')
      # restore original nan values
      dat.loc[orgnan,v]=np.nan

    # count spikes again:
    der=derive(dat[v],mader)
    med=der.median(skipna=True)
    mad=der.mad(skipna=True)
    spike=(np.abs(der-med)/mad > madth)
    remain=sum(spike)
    # flag record
    frac=float(nspike)/float(n)
    if (frac > madcr):
      flags[key] = 1
      logging.debug('[madspike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    else:
      logging.insane('[madspike] {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (remain > 0):
      flags[key] = 2
      logging.normal('[madspike]  not all spikes removed')

  return flags,dat
