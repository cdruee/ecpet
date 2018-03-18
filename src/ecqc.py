# -*- coding: utf-8 -*-
"""
Created on Tue Mar 13 19:58:34 2018

@author: druee
"""
import logging
import numbers
import numpy as np
import pandas as pd
from scipy import stats
from scipy import signal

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
# ----------------------------------------------------------------
#
# quality checks after Vickers & Mahrt (1997)
#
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
# quality check (e) in Vickers & Mahrt (1997)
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
    
    # use scipy funtions because pandas only gives unbiased
    # skew/kurtosis whereas Vickers & Mahrt do not use
    # a bias correction and Pearson’s kurtosis definition
    #
    # bias=True -> disables bias correction
    # fisher=True -> Fisher’s definition (normal ==> 0.0)
    # fisher=False -> Pearson’s definition is used (normal ==> 3.0).

    skew=stats.skew(dat[v], bias=True, nan_policy='omit')
    kurt=stats.kurtosis(dat[v], fisher=False, bias=True, nan_policy='omit')
    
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
  
  
# ----------------------------------------------------------------
#
# quality check (f) in Vickers & Mahrt (1997)
#
# Detect Discontinuities in data (using Haar transformation)
#
def  disco(conf,dat,dt):
  logging.insane('disco')
  
  l1=getconf(conf,'L1')
  wid=int((l1/dt)/2) # half window width
#  l=2*wid            # full window width
  
  flags={}
  qms={}
  for v in ec.metvar:
    fkey='_'.join([ec.val[v],'mom'])
    hkey='_'.join([ec.val[v],'qmtrs'])
    vkey='_'.join([ec.val[v],'qmvrn'])

    if (sum(dat[v].notnull()) <= 5):
      logging.warning( '[disco] too many nan data in {:s}'.format(v))
      qms[hkey]=0
      qms[vkey]=0
      flags[fkey]= 0
    else:
      # statistics and range
      stdv = dat[v].std()
#      mean = dat[v].mean()
      dmin = dat[v].min()
      dmax = dat[v].max()
      # determine scale
      scale = np.min([stdv,(dmax-dmin)/4.])
      
      # intialize quick haar transform
      wav=pd.Series([-1.]*wid+[1.]*wid)
      # do transform
      ht = signal.convolve(dat[v], wav, mode='same') / (scale*float(2*wid))
      # remember maximum tranform value
      hmax=np.max(np.abs(ht))
      #
      # variances in the left ind right half window
      # By default,the result is set to the right edge of the window.
      varl=pd.rolling_var(dat[v], wid, center=False)
      varr=varl.shift(-wid)
      # ratio variance, rememeber max value
      varrat=np.abs(varl-varr)/(np.square(stdv))
      varmax=np.max(varrat)

      qms[hkey]=hmax
      qms[vkey]=varmax
      
      # flag record      
      if (hmax > 3.):
        flags[fkey]= 2
        logging.debug('[disco] {:s} Haar max. disontinuity {:f} > 3.'.format(v,hmax))
      if (varmax > 3.):
        flags[fkey]= 2
        logging.debug('[disco] {:s} coherent variance change {:f} > 3.'.format(v,varmax))
      elif (hmax > 2.) or (varmax > 2.):
        flags[fkey]= 1
        logging.insane('[disco] {:s} elevated Haar or variance change ({:f}; {:f})'.format(v,hmax,varmax))
      else:
        flags[fkey]= 0

  return flags,qms  

# ----------------------------------------------------------------
#
# quality check (g) in Vickers & Mahrt (1997)
#
# Check stationarity of Wind
#
def  nonstat(conf,dat,dt):
  logging.insane('nonstat')
  
  n=len(dat.index)
  minred=getconf(conf,'minred') # min acceptable wind speed reduction (in 1)
  maxrn=getconf(conf,'maxrn')   # max acceptable wind speed change (in 1)
  
  # calculate mean wind vector  (opposite to wind direction!) and direction
  uxmean = dat['ux'].mean()
  uymean = dat['uy'].mean()
  hdmean = np.arctan(uxmean,uymean)/ec.deg2rad

  # average instantaneous wind
  vh=np.sqrt(np.square(dat['ux'])+np.square(dat['uy']))
  uq=vh.mean()

  red = np.sqrt(uxmean^2+uymean^2) / uq
  #  !       if (red.lt.minred) print *,'Speed reduction:',red

  #  calculate alongwind (uo) and crosswind (vo) to mean wind direction
  rho=hdmean*ec.deg2rad  
  uo = dat['ux']*np.sin(rho) - dat['uy']*np.cos(rho)
  vo = dat['ux']*np.sin(rho) - dat['uy']*np.cos(rho)
  
  #  calculate alongwind relative nonstationarity
  offset,slope=np.polyfit(np.arange(n), uo, deg=1)
  du=float(n)*slope
  # scale with wind speed average
  rnu=du/uq

  #  calculate crosswind relative nonstationarity
  offset,slope=np.polyfit(np.arange(n), vo, deg=1)
  dv=float(n)*slope
  # scale with wind speed average
  rnv=dv/uq
  
  # vector wind relative nonstationarity
  rns = np.sqrt(du*du +dv*dv)/uq

  if (red < minred or rnu > maxrn or
      rnv > maxrn or rns > maxrn):
    flag=1
  else:
    flag=0

  flags={}
  qms={}

  for v in ec.metvar:
    fkey='_'.join([ec.val[v],'nst'])
    q1key='_'.join([ec.val[v],'qmred'])
    q2key='_'.join([ec.val[v],'qmrns'])
    if v == 'ux':
      flags[fkey]=flag
      qms[q1key]=rnu
      qms[q2key]=rns
    elif v == 'uy':
      flags[fkey]=flag
      qms[q1key]=rnv
      qms[q2key]=rns
    else:
      flags[fkey]=0
      qms[q1key]=0.
      qms[q2key]=0.

  return flags,qms  

# ----------------------------------------------------------------
#
# quality check (h) in Vickers & Mahrt (1997)
#
# Check if hidden laag between w-WInd and data
#
def crosscorr(datax, datay, lag=0):
  """ Lag-N cross correlation. 
  Parameters
  ----------
  lag : int, default 0
  datax, datay : pandas.Series objects of equal length

  Returns
  ----------
  crosscorr : float
  
  https://stackoverflow.com/a/37215839
  """
  return datax.corr(datay.shift(lag))

def  lagcor(conf,dat,dt):
  logging.insane('lagcor')
  
#  n=len(dat.index)
  l2=getconf(conf,'L2')
  l=int(l2/dt)    # full window width
  limit=0.10
  
  flags={}
  qms={}
  for v in ec.metvar:
    fkey='_'.join([ec.val[v],'mom'])
    qkey='_'.join([ec.val[v],'qmlag'])
    if v=='uz':
      qms[qkey]=0.
      flags[fkey] = 0
    else:
      # remember zero-lag correlation
      rnul=crosscorr(dat[v],dat['uz'],0)
      imax=0
      if pd.notnull(rnul):
        rquit=rnul*(1.-limit)
        # loop over all lags
        rmax=0.
        lags=list(np.arange(1,l,1))+list(np.arange(-1,-l,-1))
        for i in lags:
          r=crosscorr(dat[v],dat['uz'],i)
          rmax=max([rmax,r])
          imax=i
          # speed up
          if r < rquit:
            break
      else:
        rmax=1.
        rnul=1.
      # compute index and flag
      lcor = (rmax-rnul)/rnul
      if (lcor > 0.10):
        flags[fkey] = 2
        logging.debug('[lagcor] response ratio too large: {:f}'.format(lcor))
        logging.debug('[lagcor] best correlation at {:d} records shift'.format(imax))
      else:
        flags[fkey] = 0
        logging.insane('[lagcor] max response ratio: {:f}'.format(lcor))
        logging.insane('[lagcor] best correlation at {:d} records shift'.format(imax))

  return flags,qms  


# ----------------------------------------------------------------
# ----------------------------------------------------------------
# quality checks after Mauder et al (2016)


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

#!----------------------------------------------------------------------
#
#SUBROUTINE qcfwstat (dat1,dat2,mxn,n,nsub,mdif1,mdif2,diff,flag)
#
#!----------------------------------------------------------------------
#!     Stationarity Test after Forken & Wichura 1996:
#!     in : DAT1 series (w)    : real (mxn)
#!          DAT2 series (T,q,) : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          MaX Differnece     : real
#!     out: Difference         : real
#!          qualtiy FLAG       : int
#!----------------------------------------------------------------------
#
#IMPLICIT NONE
#INTEGER :: mxn,n,nsub
#REAL    :: dat1(mxn),dat2(mxn),mdif1,mdif2,diff
#INTEGER :: flag
#
#INTEGER :: il(nsub),ir(nsub),nv(nsub) ,i,j
#REAL    :: x(nsub),y(nsub),xy(nsub) ,covi(nsub),com,coo
#LOGICAL :: ok(n)
#
#CALL log_insane('qcfwstat')
#! determine the subrecords
#DO i=1,nsub
#  ir(i)=i*(n/nsub)
#END DO
#il(1)=1
#DO i=2,nsub
#  il(i)=ir(i-1)+1
#END DO
#! find the not-nan values
#where (.NOT.isnan(dat1(1:n)).AND..NOT.isnan(dat2(1:n)))
#ok=.true.
#elsewhere
#ok=.false.
#endwhere
#! caculate subrecord variances
#x=0.
#y=0.
#xy=0.
#nv=0
#DO i=1,nsub
#  DO j=il(i),ir(i)
#    IF (ok(j)) THEN
#      x(i) =x(i) +dat1(j)
#      y(i) =y(i) +dat2(j)
#      xy(i)=xy(i)+dat1(j)*dat2(j)
#      nv(i)=nv(i)+1
#    END IF
#  END DO
#  covi(i)=1./REAL(nv(i)-1)*(xy(i)-(x(i)*y(i))/REAL(nv(i)))
#END DO
#com=sum(covi)/REAL(nsub)
#! calculate full-record covariance (after F&w 1996, NOT F&etal.2004)
#coo=1./REAL(sum(nv)-1)*(sum(xy)-sum(x)*sum(y)/REAL(sum(nv)))
#diff=ABS((com-coo)/coo)
#! flag if too large differnces
#IF (diff > mdif1) THEN
#  flag = 1
#CALL log_insane('[qcfwstat] difference elevated  :'//rstr(100.*diff)//'%')
#END IF
#IF (diff > mdif2) THEN
#  flag = 2
#  CALL log_debug('[qcfwstat] difference too large :'//rstr(100.*diff)//'%')
#END IF
#END SUBROUTINE
#
#
#!----------------------------------------------------------------------
#
#SUBROUTINE qccotrend (dat1,dat2,mxn,n,mxdiff,diff,flag)
#
#!----------------------------------------------------------------------
#!     Stationarity Test for influence of trends
#!     in : DAT1 series (w)    : real (mxn)
#!          DAT2 series (T,q,) : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          MaX Differnece     : real
#!     out: Difference         : real
#!          qualtiy FLAG       : int
#!----------------------------------------------------------------------
#
#IMPLICIT NONE
#INTEGER :: mxn,n
#REAL    :: dat1(mxn),dat2(mxn),mxdiff,diff
#INTEGER :: flag
#
#INTEGER :: i,k,l,nv(2),nc
#REAL    :: dat(2,n),off(2,2),fac(2,2)
#DOUBLE PRECISION :: x,y,x2,xy
#DOUBLE PRECISION :: cov(2)
#
#CALL log_insane('qccotrend')
#dat(1,1:n)=dat1(1:n)
#dat(2,1:n)=dat2(1:n)
#! linear regressions
#DO k=1,2
#  x=0.
#  y=0.
#  x2=0.
#  xy=0.
#  nv(k)=0
#  DO i=1,n
#    IF (.NOT.isnan(dat(k,i))) THEN
#      x =x +DBLE(i)
#      x2=x2+DBLE(i)*DBLE(i)
#      y =y +dat(k,i)
#      xy=xy+dat(k,i)*DBLE(i)
#      nv(k)=nv(k)+1
#    END IF
#  END DO
#  IF (nv(k) <= 2)THEN
#    CALL log_warning('[qccotrend]  not enough data !')
#    diff=0.
#    flag=0
#    RETURN
#  END IF
#  x =x /DBLE(nv(k))
#  x2=x2/DBLE(nv(k))
#  y =y /DBLE(nv(k))
#  xy=xy/DBLE(nv(k))
#  fac(k,1)=REAL((xy-x*y)/(x2-x*x))
#  off(k,1)=REAL(y-((xy-x*y)/(x2-x*x))*x)
#  fac(k,2)=0.
#  off(k,2)=REAL(y)
#END DO
#! calculate covariances (1=detrended,2=minus-mean)
#DO l=1,2
#  x=0.
#  y=0.
#  xy=0.
#  nc=0
#  DO i=1,n
#    IF (.NOT.isnan(dat(1,i)).AND..NOT.isnan(dat(2,i))) THEN
#      nc=nc+1
#      x =x +(dat(1,i)-(off(1,l)+fac(1,l)*REAL(i)))
#      y =y +(dat(2,i)-(off(2,l)+fac(2,l)*REAL(i)))
#      xy=xy+(dat(1,i)-(off(1,l)+fac(1,l)*REAL(i)))  &
#          *(dat(2,i)-(off(2,l)+fac(2,l)*REAL(i)))
#    END IF
#    cov(l)=1./REAL(nc-1)*(REAL(xy-(x+y))/REAL(nc))
#  END DO
#END DO
#! flag if too many spikes
#diff = REAL((cov(2)-cov(1))/cov(2))
#!       print *,diff,cov(1),cov(2)
#flag = 0
#IF (ABS(diff) > mxdiff) THEN
#  flag = 2
#  CALL log_debug('[qccotrend] difference too large :'//rstr(100.*diff)//'%')
#END IF
#END SUBROUTINE
#
#!----------------------------------------------------------------------
#
#SUBROUTINE qcbeta (DATA,mxn,n,tol,det,dev,param,flag)
#
#!----------------------------------------------------------------------
#!     Check if higher moments are in range
#!     in : DATA series        : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          tol                : real
#!          det                : logical
#!     out: flag  : int
#!          dev   : real
#!          param : real(4)
#!----------------------------------------------------------------------
#!     param can be used to estimate the pdf of data:
#!     pdf(x)=G(p)*G(q)/G(p+q)*(x-min)**(p-1)*(max-x)**(q-1)
#!     where
#!     G = the Gamma function,
#!     p = param(1), q = param(2),
#!     min = param(3), max = param(4).
#!     min and max can also be used for comparison with the actual
#!     sample min and max of x, or boundary-layer min & max
#!     Note:
#!     pdf                           r       rootterm
#!     lowest possible kurt          0       >0
#!     beta                          >0      >0
#!     gaussian, border beta/lepto   1/0     1/0
#!     more leptokurtic than beta    <0      nan
#!----------------------------------------------------------------------
#!        use ec_nan
#
#IMPLICIT NONE
#INTEGER, intent (in) :: mxn,n
#REAL, intent (in)    :: tol
#LOGICAL, intent(in)  :: det
#REAL, intent (inout) :: DATA(mxn)
#INTEGER, intent (out):: flag
#REAL, intent (out)   :: dev
#REAL, intent (out)   :: param(4)
#INTEGER  :: i,nv
#DOUBLE PRECISION  :: sumx,sumy,sumx2,sumxy,d2sum,d3sum,d4sum
#REAL  :: xq,yq,a,diff,skew,kurt
#REAL  :: r, rootterm, helpparam(2), range
#LOGICAL  :: ok(mxn)
#
#CALL log_insane('qcbeta')
#flag=0
#!  create non-nan mask
#where (.NOT.isnan(DATA))
#ok=.true.
#elsewhere
#ok=.false.
#endwhere
#IF (count(ok) <= 5) THEN
#CALL log_error( '[qcbeta] too many NAN data')
#  flag=1
#  dev=nan
#  param=(/ nan, nan, nan, nan /)
#  RETURN
#END IF
#!  linear regression of non-nan values to eliminate trend
#sumx = 0.
#sumy = 0.
#sumxy = 0.
#sumx2 = 0.
#nv=0
#DO i= 1,n
#  IF (ok(i)) THEN
#    sumx  = sumx + DBLE(i)
#    sumy  = sumy + DBLE(DATA(i))
#    sumxy = sumxy+ DBLE(i)*DBLE(DATA(i))
#    sumx2 = sumx2+ DBLE(i)*DBLE(i)
#    nv=nv+1
#  END IF
#END DO
#xq = SNGL(sumx)/FLOAT(nv)
#yq = SNGL(sumy)/FLOAT(nv)
#a  = SNGL((sumxy-sumx*sumy/DBLE(nv))/(sumx2-sumx*sumx/DBLE(nv)))
#! Detrending may be disabled since then param might be more meaningful
#IF (.NOT.(det)) THEN
#  a = 0.
#END IF
#!  calculate difference terms of higher moments
#d2sum = 0.
#d3sum = 0.
#d4sum = 0.
#DO i= 1,n
#  IF (ok(i)) THEN
#    diff  = DATA(i)- ( yq + (FLOAT(i)-xq)*a)
#    d2sum = d2sum+DBLE(diff*diff)
#    d3sum = d3sum+DBLE(diff*diff*diff)
#    d4sum = d4sum+DBLE(diff*diff*diff*diff)
#  END IF
#END DO
#! skewness, kurtosis
#skew = (SNGL(d3sum)/FLOAT(nv))/(SQRT(SNGL(d2sum)/FLOAT(nv))**3)
#kurt = (SNGL(d4sum)/FLOAT(nv))/((SNGL(d2sum)/FLOAT(nv))**2)
#!        write(*,*) skew, kurt !!!
#! test criteria
#! if skew=0, dev indicates kurt deviation from Gaussian
#! else dev indicates deviation from borderline beta - gamma
#dev=kurt-(3.+1.5*skew)
#param=(/ nan, nan, nan, nan /)
#IF (dev>=0) THEN
#! pdf more leptokurtic than a beta distribution
#! (limiting case at skew=0: Gaussian)
#  flag = 1
#  r = nan
#  rootterm = nan
#  helpparam = (/ nan, nan /)
#! even more leptokurtic than user-defined tolerance?
#  IF (dev>tol) THEN
#    flag = 2
#    CALL log_debug('[qcbeta] too leptokurtic :'//rstr(dev))
#  END IF
#ELSE
#! calculate parameters of beta distribution, if possible
#  r = 6.*(kurt-skew**2-1.)/(6.+3.*skew**2-2.*kurt)
#  rootterm = (r+2.)**2*skew**2+16.*(r+1.)
#  rootterm = (r+2.)*SQRT(skew**2/rootterm)
#  helpparam(1) = r/2.*(1.+rootterm)
#  helpparam(2) = r/2.*(1.-rootterm)
#  IF (skew>0) THEN
#    param(1) = minval(helpparam)
#    param(2) = maxval(helpparam)
#  ELSE
#    param(1) = maxval(helpparam)
#    param(2) = minval(helpparam)
#  END IF
#  range=SQRT((param(1)+param(2)+1.)/(param(1)*param(2)))
#  range=range*(SNGL(d2sum)/FLOAT(nv))*(param(1)+param(2))
#  param(3) = yq-range*param(1)/(param(1)+param(2))
#  param(4) = param(3)+range
#  IF ((param(1) < 1.).AND.(param(2) < 1.)) THEN
#! bimodal (U-shaped) beta distribution
#! probably indicates jump in timeseries of data
#    flag = 2
#    CALL log_debug('[qcbeta] bimodal distribution :'// &
#                   rstr(param(1))//' '//rstr(param(2)))
#  ELSE IF ((param(1) < 1.).OR.(param(2) < 1.)) THEN
#! J-shaped beta distribution:
#! strongly non-gaussian but still may be ok
#    flag = 1
#  ELSE
#! unimodal, similar-to-gaussian beta distribution
#    flag = 0
#  END IF
#END IF
#
#END SUBROUTINE
#
#!----------------------------------------------------------------------
#
#SUBROUTINE qcvarstat (DATA,mxn,n,l,varlim,varmax,flag)
#
#!----------------------------------------------------------------------
#!     Quality check:
#!     Detect Discontinuities in varianceblablablablabbkbkjkljgjjlghl
#!     in : DATA series        : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          L Haar window width: int
#!          VARiance change LIM: real
#!     out: VARiance MAX value : real
#!          Instationarity FLAG: int
#!----------------------------------------------------------------------
#IMPLICIT NONE
#INTEGER :: mxn,n,l
#REAL :: DATA(mxn),varlim
#INTEGER :: flag
#
#INTEGER :: i,il,ir,j,ln,rn
#REAL :: stdv
#REAL :: varl,varr,varrat,varmax
#DOUBLE PRECISION :: lx,lx2,rx,rx2
#LOGICAL :: ok(mxn)
#
#CALL log_insane('qcvarstat')
#flag=0
#varmax=0.
#!  create non-nan mask
#where (.NOT.isnan(DATA))
#ok=.true.
#elsewhere
#ok=.false.
#endwhere
#IF (count(ok) <= 5) THEN
#  CALL log_warning( '[qcvarstat]  too many NAN data')
#  RETURN
#END IF
#! calculate mean and stdv and range
#stdv = stdv_nan(DATA(1:n))
#! initialize subwindow variance
#i=l/2
#il = 1
#ir = l
#lx  = 0.
#lx2 = 0.
#rx  = 0.
#rx2 = 0.
#rn=0
#ln=0
#DO j=il,i
#  IF (ok(j)) THEN
#    lx = lx + DBLE(DATA(j))
#    lx2= lx2+ DBLE(DATA(j)*DATA(j))
#    ln= ln+ 1
#  END IF
#END DO
#DO j=i+1,ir
#  IF (ok(j)) THEN
#    rx = rx + DBLE(DATA(j))
#    rx2= rx2+ DBLE(DATA(j)*DATA(j))
#    rn= rn+ 1
#  END IF
#END DO
#! loop data
#DO i=1+l/2,n-l/2
#  il = i-l/2+1
#  ir = i+l/2
#! do quick subwindow variances with nan removal
#  IF (ok(il-1)) THEN
#    lx = lx - DBLE(DATA(il-1))
#    lx2= lx2- DBLE(DATA(il-1)*DATA(il-1))
#    ln = ln - 1
#  END IF
#  IF (ok(i)) THEN
#    lx = lx + DBLE(DATA(i))
#    lx2= lx2+ DBLE(DATA(i)*DATA(i))
#    ln = ln + 1
#    rx = rx - DBLE(DATA(i))
#    rx2= rx2- DBLE(DATA(i)*DATA(i))
#    rn = rn - 1
#  END IF
#  IF (ok(ir)) THEN
#    rx = rx + DBLE(DATA(ir))
#    rx2= rx2+ DBLE(DATA(ir)*DATA(ir))
#    rn = rn + 1
#  END IF
#  IF (ln > 2) THEN
#    varl=REAL(lx2/DBLE(ln-1)-(lx**2)/(DBLE(ln)*DBLE(ln-1)))
#  ELSE
#    varl=nan
#  END IF
#  IF (rn > 2) THEN
#    varr=REAL(rx2/DBLE(rn-1)-(rx**2)/(DBLE(rn)*DBLE(rn-1)))
#  ELSE
#    varr=nan
#  END IF
#!         print *,ln,rn,lx,lx2,rx,rx2
#!      &         ,lx2/dble(ln-1)-(lx**2)/(dble(ln)*dble(ln-1))
#!      &         ,rx2/dble(rn-1)-(rx**2)/(dble(rn)*dble(rn-1))
#  IF (notnan(varl).AND.notnan(varr)) THEN
#    varrat=ABS(varl-varr)/(stdv**2)
#!           print *,mean,varl,varr,(stdv**2),varrat
#    varmax=MAX(varmax,varrat)
#  END IF
#END DO
#!  set flags if needed
#IF (varmax > varlim) THEN
#  flag = 2
#  CALL log_debug('[qmvarstat] variance change '//rstr(varmax)//' > '//rstr(varlim))
#ELSE
#  flag=0
#  CALL log_insane('[qcvarstat] max. variance change:'//rstr(varmax))
#END IF
#
#END SUBROUTINE
#
#!----------------------------------------------------------------------
#
#SUBROUTINE qcfturb (dat1,dat2,mxn,n,l,ftmin1,ftmin2,fturb,flag)
#
#!----------------------------------------------------------------------
#!     Stationarity Test after Forken & Wichura 1996:
#!     in : DAT1 series (w)    : real (mxn)
#!          DAT2 series (T,q,) : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          subwindow Length   : real
#!          F_Turb min. soft fl: real
#!          F_Turb min. hard fl: real
#!     out: F_TURB             : real
#!          qualtiy FLAG       : int
#!----------------------------------------------------------------------
#
#IMPLICIT NONE
#INTEGER  :: mxn,n,l
#REAL  :: dat1(mxn),dat2(mxn),ftmin1,ftmin2,fturb
#INTEGER  :: flag
#
#INTEGER  :: il(n),ir(n),nv(n) ,i,j,nsub,need,in
#REAL  :: x(n),y(n),xy(n) ,covi(n),cova(n)  &
#    ,covsum,cumsum,ft,flrat
#LOGICAL  :: ok(n),free(n)
#
#CALL log_insane('qcfturb')
#! fraction of total flux used as threshold
#flrat=0.90
#! determine the subrecords
#IF (l <= 0) THEN
#  CALL log_warning( '[qcfturb]  subwindow too short')
#  RETURN
#END IF
#nsub=n/l
#IF (nsub <= 2) THEN
#  CALL log_warning( '[qcfturb]  not enough data')
#  RETURN
#END IF
#DO i=1,nsub
#  il(i)=1+(i-1)*l
#  ir(i)=i*l
#END DO
#! find the not-nan values
#where (.NOT.isnan(dat1(1:n)).AND..NOT.isnan(dat2(1:n)))
#ok=.true.
#elsewhere
#ok=.false.
#endwhere
#! caculate subrecord variances and their sum
#x=0.
#y=0.
#xy=0.
#nv=0
#covi=0.
#cova=0.
#free=.false.
#DO i=1,nsub
#  DO j=il(i),ir(i)
#    IF (ok(j)) THEN
#      x(i) =x(i) +dat1(j)
#      y(i) =y(i) +dat2(j)
#      xy(i)=xy(i)+dat1(j)*dat2(j)
#      nv(i)=nv(i)+1
#    END IF
#  END DO
#  IF (nv(i) > 1) THEN
#    covi(i)=1./REAL(nv(i)-1)*(xy(i)-(x(i)*y(i))/REAL(nv(i)))
#  ELSE
#    covi(i)=0.
#  END IF
#  cova(i)=ABS(covi(i))
#  free(i)=.true.
#END DO
#covsum=sum(covi,free)
#IF (covsum == 0) THEN
#  CALL log_warning( '[qcfturb] not enough covariances')
#  RETURN
#END IF
#! sum subrecord covariances, statring with the largest amounts
#! and remember when 90% of full-record value are reached
#need=1
#cumsum=0
#DO i=1,nsub
#  in=maxloc(cova,1,free)
#  in=i
#  free(in)=.false.
#  cumsum=cumsum+covi(in)
#  IF (cumsum/covsum < flrat) THEN
#    need=i
#  END IF
#!         print *,i,cumsum/covsum,need
#END DO
#ft=REAL(need)/REAL(nsub)
#fturb=MIN(1.0,ft/flrat)
#! flag if too large differnces
#IF (fturb < ftmin1) THEN
#  flag = 1
#END IF
#IF (fturb < ftmin2) THEN
#  flag = 2
#  CALL log_debug('[qcfturb] turbulence too intermittent :'//rstr(100.*fturb)//'%')
#END IF
#END SUBROUTINE
#
#!----------------------------------------------------------------------
#
#SUBROUTINE dolagcor (uwnd,vwnd,wwnd,posson,posdat,uyaw,xyaw  &
#    ,mxn,n,l,dt,DATA,tshift)
#
#!----------------------------------------------------------------------
#!     Do lag correction:
#!     find shift for maximum correlation and then
#!     shift data to a lag that corresponds to the eddy-travel time
#!     between anemometer and scalar sensor
#!     in : U-WiND series      : real (mxn)
#!          v-WiND series      : real (mxn)
#!          W-WiND series      : real (mxn)
#!          POSition SONic     : real (3)
#!          POSition DATa sensr: real (3)
#!          U-wind HeaDinG     : real
#!          X-coord. HeaDinG   : real
#!          MXN array dim.     : int
#!          Number of data     : int
#!          max. Lag (rec)     : int
#!          Delta Time of data : real
#!     i/o: scalar DATA        : real (mxn)
#!     out: shIft for MAX.cor. : int
#!          shIft for sepearat.: int
#!----------------------------------------------------------------------
#
#IMPLICIT NONE
#INTEGER, intent(in)   :: mxn,n,l
#REAL, intent(in)      :: uwnd(mxn),vwnd(mxn),wwnd(mxn)
#REAL, intent(in)      :: posson(3),posdat(3),uyaw,xyaw,dt
#REAL, intent(inout)   :: DATA(mxn)
#
#REAL, PARAMETER      :: limit=0.10
#INTEGER  :: i,j,imax,nn,ip,l1(2),l2(2),l3(2)
#INTEGER  :: isep,shift
#DOUBLE PRECISION  :: sumx,sumy,sumxy,sumx2,sumy2,cov,sigx,sigy
#REAL  :: r,rmax,rnul,rquit
#REAL  :: umean,vmean,ugeo,vgeo,phi
#REAL  :: dx,dy,dxgeo,dygeo
#REAL  :: sep,wsep,tsep,tshift
#
#CALL log_insane('dolagcor')
#rquit=0
#rmax = 0
#imax = 0
#rnul=nan
#l1=(/0,-1/)
#l2=(/l,-l/)
#l3=(/1,-1/)
#! loop over all lags
#pass: DO ip=1,2
#!        print *,'ip',ip,l1(ip),l2(ip),l3(ip)
#  DO i=l1(ip),l2(ip),l3(ip)
#    sumx = 0.
#    sumy = 0.
#    sumx2= 0.
#    sumy2= 0.
#    sumxy= 0.
#    nn=0
#! compute each correlation
#    DO j=l+1,n-l
#      IF (notnan(DATA(j-i)).AND.notnan(wwnd(j))) THEN
#        sumx  = sumx  +DBLE(DATA(j-i))
#        sumx2 = sumx2 +DBLE(DATA(j-i)*DATA(j-i))
#        sumy  = sumy  +DBLE(wwnd(j))
#        sumy2 = sumy2 +DBLE(wwnd(j)*wwnd(j))
#        sumxy = sumxy +DBLE(DATA(j-i)*wwnd(j))
#        nn=nn+1
#      END IF
#    END DO
#! compute correlations only if data are present
#    IF (nn > 2) THEN
#      cov  = (sumxy-sumx*sumy/DBLE(nn))/DBLE(nn)
#      sigx = SQRT((sumx2-sumx*sumx/DBLE(nn))/DBLE(nn-1))
#      sigy = SQRT((sumy2-sumy*sumy/DBLE(nn))/DBLE(nn-1))
#      r = SNGL(cov/(sigx*sigy))
#      IF (ABS(r) > rmax) THEN
#        rmax = ABS(r)
#        imax = i
#      END IF
#    ELSE
#      r=nan
#      imax=0
#    END IF
#!         print *,i,r,(r-rnul)/rnul,rmax
#! remember zero-lag correlation only if data are present
#    IF (i == 0) THEN
#      IF (notnan(r)) THEN
#        rnul = ABS(r)
#        rquit=rnul*(1.-limit)
#        CALL log_insane('[dolagcor] quit below'//rstr(rquit))
#      ELSE
#        rnul=nan
#! quit subroutine if zero-lag correlation is nan
#        RETURN
#      END IF
#    ELSE
#! quit ip if lag correlation drops off
#      IF (notnan(r).AND.ABS(r) < rquit) THEN
#      CALL log_insane('[dolagcor] ip '//istr(ip)//' quit at'// &
#                      istr(abs(i))//' of '//istr(l) )
#        cycle pass
#      END IF
#    END IF
#  END DO
#END DO pass
#CALL log_debug('[dolagcor] max response ratio: '//rstr((rmax-rnul)/rnul))
#CALL log_debug('[dolagcor] corresponding shift: '//rstr(imax*dt)// &
#               ' s or '//istr(imax)//' rec')
#! compute expected lag due to wind
#!     mean wind
#umean=mean_nan(uwnd(1:n))
#vmean=mean_nan(vwnd(1:n))
#!     mean wind in geographic corrdinates
#phi=uyaw+180.
#ugeo=SIN(phi*deg2rad)*umean-COS(phi*deg2rad)*vmean
#vgeo=COS(phi*deg2rad)*umean+SIN(phi*deg2rad)*vmean
#!     sensor separation (anemometer to scalar)
#dx=posdat(1)-posson(1)
#dy=posdat(2)-posson(2)
#!     sensor separation in geographic corrdinates
#dxgeo=SIN(xyaw*deg2rad)*dx-COS(xyaw*deg2rad)*dy
#dygeo=COS(xyaw*deg2rad)*dx+SIN(xyaw*deg2rad)*dy
#!     sensor separation direction unity vector
#sep=SQRT(dxgeo**2+dygeo**2)
#dxgeo=dxgeo/sep
#dygeo=dygeo/sep
#!     scalar product is wind speed compunent along separation
#wsep=-ugeo*dxgeo-vgeo*dygeo
#tsep=sep/wsep
#isep=nint(tsep/dt)
#CALL log_debug('[dolagcor] mean wind: '//rstr(SQRT(ugeo**2+vgeo**2))// &
#    ' m/s from '//istr(nint(MOD(180.+ATAN2(ugeo,vgeo)/deg2rad,360.)))//' deg')
#CALL log_debug('[dolagcor] mean wind along separation: '//rstr(wsep)//' m/s')
#CALL log_debug('[dolagcor] corresponding shift: '//rstr(tsep)//' s or '//istr(isep)//' rec')
#! apply correction
#!       shift=isep+imax
#shift=imax-isep
#CALL log_debug('[dolagcor] shift applied      : '//rstr(shift*dt)//' s or '//istr(shift)//' rec')
#IF (shift > 0) THEN
#  DATA(1+shift:n)=DATA(1:n-shift)
#ELSE IF (shift < 0) THEN
#  DATA(1:n+shift)=DATA(1-shift:n)
#END IF
#! output
#tshift=dt*shift
#END SUBROUTINE
