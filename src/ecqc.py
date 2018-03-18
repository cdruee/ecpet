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
# get a configuration value from the QC group and test if it's a number
#
def getkeys(code):
 pass 

# ----------------------------------------------------------------
#
# quality check (d) in Vickers & Mahrt (1997)
# check absolute limits of wind, temperture and gas composition
#
def limit(conf,dat):

  logging.insane('qc.limit')
  
  flags={}

  pn=['limu','limw','limtl','limth','limql','limqh','limcl','limch']
  pv={x:getconf(conf,x) for x in pn}
  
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
# quality check (a) in Vickers & Mahrt (1997)
# remove spikes from values series
#
def vmspike (conf,dat,dt):
  logging.insane('vmspike')

  flags={ '_'.join([ec.val[x],'spk']):0 for x in ec.metvar }
  qms={ '_'.join([ec.val[x],'qmspk']):np.nan for x in ec.metvar }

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
    fkey='_'.join([ec.val[v],'spk'])
    qkey='_'.join([ec.val[v],'qmspk'])
    nospike=len(dat.index)
    total_removed=0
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
      # add up spikes  removed
      removed = sum(mask==True)
      total_removed += removed
      # spikes not removed in this pass
      nospike=sum(spike>0) - removed
      frac=float(removed)/float(n)
      logging.insane('iteration #{:d} spikes removed: {:d}'.format(it,removed))

    qms[qkey]=float(total_removed)/float(n)
    if (total_removed > int(float(n)*crit)):
      flags[fkey] = 1
      logging.debug('[vmspike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (nospike > 0):
      flags[fkey] = 2
      logging.normal('not all {:s} spikes removed'.format(v))

  return flags,qms,dat


# ----------------------------------------------------------------
#
# quality check 9
# Spike detection based on change rate
#       returns despiked data
#
def ratespike (conf,dat):
  logging.insane('ratepike')

  flags={}
  qms={}
       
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
    fkey='_'.join([ec.val[v],'chr'])
    qmkey='_'.join([ec.val[v],'qmmrat'])
    qfkey='_'.join([ec.val[v],'qmcsp'])
    
    # rate = forward difference (dfault axis= alon cloumns)
    rate=dat[v].diff().shift(-1)
    # store quality measure: max change rate
    qms[qmkey]=np.max(np.abs(rate))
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
    # store quality measure: fraction of spikes
    qms[qfkey]=frac
    if (frac > mxfrac):
      flags[fkey] = 1
      logging.debug('[ratespike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    else:
      logging.insane('[ratespike] {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (remain > 0):
      flags[fkey] = 2
      logging.normal('[ratespike]  not all spikes removed')

  return flags,qms,dat

# ----------------------------------------------------------------
#
# quality check 10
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

  flags={}
  qms={}

  n=len(dat.index)
  fill=getconf(conf,'spfill')
  mader=getconf(conf,'mader')
  madth=getconf(conf,'madth')
  madcr=getconf(conf,'madcr')
  
  # for each variable expicitly:
  for v in ec.metvar:
    logging.debug ('mad: despiking {:s}'.format(v))
    fkey='_'.join([ec.val[v],'mad'])
    qkey='_'.join([ec.val[v],'qmmsp'])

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
    # store quality measure: fraction of spikes
    qms[qkey]=frac
    if (frac > madcr):
      flags[fkey] = 1
      logging.debug('[madspike] numerous {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    else:
      logging.insane('[madspike] {:s} spikes : {:f}%'.format(v,round(frac*100.)))
    if (remain > 0):
      flags[fkey] = 2
      logging.normal('[madspike]  not all spikes removed')

  return flags,qms,dat


# ----------------------------------------------------------------
#
# quality check (b) in Vickers & Mahrt (1997)
#
# Resolution of data sufficient for flux calculations
#
def ampres (conf,dat):
  
  n=len(dat.index)
  wid=getconf(conf,'widampres')
  maxempty=getconf(conf,'mxem')
  nbin=100

  logging.insane('ampres')
  flags={}
  qms={}
  
  if (n < wid):
    logging.warning('[ampres] not enough data')
    flags={ '_'.join([ec.val[v],'res']):2 for v in ec.var }
    qms={ '_'.join([ec.val[v],'qmebi']):0 for v in ec.var }
  else:
    for v in ec.metvar:
      logging.debug ('res: binning {:s}'.format(v))
      fkey='_'.join([ec.val[v],'res'])
      qkey='_'.join([ec.val[v],'qmebi'])
      if v=='pres':
        # test fails most barometers without consequences
        # -> never test pres
        fracempty=0
      else:  
        empty=[]
        # half-overlapping windows
        for i in np.arange(0,n-wid,int(wid/2),int):
          if sum(dat.loc[i:(i+wid-1),v].notnull()) > 2:
            # calculate bin range from mean and stdv and range of data
            stdv = dat.loc[i:(i+wid-1),v].std()
            mean = dat.loc[i:(i+wid-1),v].mean()
            rmin = dat.loc[i:(i+wid-1),v].min()
            rmax = dat.loc[i:(i+wid-1),v].max()
            if (rmax-rmin > 7.*stdv):
              rmin = mean - 3.5*stdv
              rmax = mean + 3.5*stdv
            bins=np.linspace(rmin,rmax,nbin+1)
            # classify data
            cnt=pd.cut(dat.loc[i:(i+wid-1),v],bins).value_counts()
            # count empty bins
            empty.append(sum(cnt==0))

          # print i,rmin,rmax,empty[-1]
            
        # do not fail series is emtpy
        if len(empty) == 0:
          maxem=0
        # remebmber maximum value
        else:
          maxem = max(empty)
        # flag window as too low resolution if too many bins empty
        fracempty=float(maxem)/float(nbin)

      qms[qkey]=fracempty
      if (fracempty > maxempty):
        logging.debug('[ampres] too many empty bins: {:f}%'.format(round(100.*fracempty)))
        flags[fkey] = 2
      else:
        logging.insane('[ampres] fracempty {:f}%'.format((100.*fracempty)))

  return flags,qms
  
# ----------------------------------------------------------------
#
# quality check (c) in Vickers & Mahrt (1997)
#
# Data do not "stick" to certain values
#
def dropout (conf,dat):
  
  n=len(dat.index)
  wid=getconf(conf,'widdropout')
  con1=getconf(conf,'maxcon1')
  con2=getconf(conf,'maxcon2')
  nbin=100

  logging.insane('dropout')
  flags={}
  qms={}
  
  if (n < wid):
    logging.warning('[dropout] not enough data')
    flags={ '_'.join([ec.val[v],'drp']):2 for v in ec.var }
    qms={ '_'.join([ec.val[v],'qmcon']):0 for v in ec.var }
  else:
    for v in ec.metvar:
      logging.debug ('drp: binning {:s}'.format(v))
      fkey='_'.join([ec.val[v],'drp'])
      qkey='_'.join([ec.val[v],'qmcon'])
      if v=='pres':
        # test fails most barometers without consequences
        # -> never test pres
        fail=False
        maxcon=0
      else:  
        fail=False
        con=[]
        # half-overlapping windows
        for i in np.arange(0,n-wid,int(wid/2),int):
          if sum(dat.loc[i:(i+wid-1),v].notnull()) > 2:
            # calculate bin range from mean and stdv and range of data
            stdv = dat.loc[i:(i+wid-1),v].std()
            mean = dat.loc[i:(i+wid-1),v].mean()
            rmin = dat.loc[i:(i+wid-1),v].min()
            rmax = dat.loc[i:(i+wid-1),v].max()
            if (rmax-rmin > 7.*stdv):
              rmin = mean - 3.5*stdv
              rmax = mean + 3.5*stdv
            bins=np.linspace(rmin,rmax,nbin+1)
            # classify data
            y=pd.cut(dat.loc[i:(i+wid-1),v],bins)
            # count continuous values
            # https://stackoverflow.com/a/27626699
            cc=y.groupby((y != y.shift()).cumsum()).cumcount() + 1
            # find maximum in each class
            cb=cc.groupby(y).cummax()
            # flag window as too low resolution if too many bins empty
            if (np.max(cb[9:90]) > int(con1*float(wid)) or
                np.max(cb[89:100]) > int(con2*float(wid)) or
                np.max(cb[0:10]) > int(con2*float(wid))):
              fail=True
            con.append(np.max(cb))
            
        # do not fail series is emtpy
        if len(con) == 0:
          maxcon=0
        # remebmber maximum value
        else:
          maxcon = max(con)
        # flag window as too low resolution if too many bins empty
        mcon=float(maxcon)/float(wid)

      qms[qkey]=mcon
      if (fail==True):
        logging.debug('[dropout] too many consecutive values: {:.0f}'.format(maxcon))
        flags[fkey] = 2
      else:
        logging.insane('[dropout] max. consecutive values {:.0f}'.format(maxcon))

  return flags,qms  

# ----------------------------------------------------------------
#
# quality check (d) in Vickers & Mahrt (1997)
#
# Detect strange higher moments in data
#
def  himom(conf,dat):
  logging.insane('himom')
  
  flv=[1,2]
  maxskew=[getconf(conf,'maxskew_1'),getconf(conf,'maxskew_2')]
  minkurt=[getconf(conf,'minkurt_1'),getconf(conf,'minkurt_2')]
  maxkurt=[getconf(conf,'maxkurt_1'),getconf(conf,'maxkurt_2')]

  flags={}
  qms={}
  for v in ec.metvar:
    fkey='_'.join([ec.val[v],'mom'])
    skey='_'.join([ec.val[v],'qmskw'])
    kkey='_'.join([ec.val[v],'qmkrt'])
    
    skew=dat[v].skew()
    kurt=dat[v].kurtosis()
    
    qms[skey]=skew
    qms[kkey]=kurt

    flags[fkey]=0
    # flag skewness
    for i in range(2):
      if (np.abs(skew) > maxskew[i]):
        flags[fkey] = max([flags[fkey],flv[i]])
    # flag kurtosis
    for i in range(2):
      if (kurt > maxkurt[i] or kurt < minkurt[i]):
        flags[fkey] = max([flags[fkey],flv[i]])
    
    if flags[fkey] == 2:
      logging.debug('[himom] excessive moments: skew: {:F}, kurtosis: {:f}'.
                    format(skew,kurt))
    elif flags[fkey] == 1:     
      logging.insane('[himom] higher moments: skew: {:F}, kurtosis: {:f}'.
                    format(skew,kurt))

  return flags,qms  
   