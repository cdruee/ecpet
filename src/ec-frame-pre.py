# -*- coding: utf-8 -*-


import argparse
#import datetime as dt
import dateutil.parser
#import pytz
#import io,sys
import re
import os
#import subprocess
#import tempfile
import numpy as np
import pandas as pd
from multiprocessing import Pool
#
# extended logging
# 
import logging
# 
#
# upgrade logging
#
if not hasattr(logging, 'INSANE'):
  logging.INSANE=5
  logging.addLevelName(logging.INSANE,'INSANE')
  def INSANE(self, message, *args, **kws):
    self.log(logging.INSANE, message, *args, **kws)
  logging.Logger.insane=INSANE
  logging.insane=logging.root.insane
  #
if not hasattr(logging, 'NORMAL'):
  logging.NORMAL=25
  logging.addLevelName(logging.NORMAL,'NORMAL')
  def NORMAL(self, message, *args, **kws):
    self.log(logging.NORMAL, message, *args, **kws)
  logging.Logger.normal=NORMAL
  logging.normal=logging.root.normal

#
# import common modules
#
from ecutils import  unquote,isglob,dms2deg,deg2dms,string_to_interval
import ecfile
import ecconfig 
import ecdb

# ----------------------------------------------------------------
#
#  convert column numbers into column names
#  
def check_raw_columns(conf):
  # default -- toa5
  if 'RawFormat' not in conf or conf['RawFormat']=='toa5':
    #
    # test fast and slow data seperatedly
    #  
    sf=[
        ['RawSlowData',
         ['slowfmt.Tref_col','slowfmt.RelHum_col',
          'slowfmt.Pref_col'],
        ],
        ['RawFastData',
         ['fastfmt.U_col','fastfmt.V_col','fastfmt.W_col',
          'fastfmt.Tsonic_col','fastfmt.Tcouple_col',
          'fastfmt.Humidity_col','fastfmt.CO2_col',
          'fastfmt.Press_col','fastfmt.diag_col',
          'fastfmt.agc_col'],
        ]
       ]
    #
    # for each pass (slow/fast data) get name of the
    #    config paramters for file list (filepar)
    #    and column numbers (colpar) from the list above
    #    
    for filepar,colpar in sf:
      h=[]
      # 
      # get the header for each file
      #
      for ff in [os.path.join(conf['RawDir'],x) for x in conf[filepar].split()]:
        hh=ecfile.toa5_get_header(ff)
        hh['dbcolumn']=[ecdb.dbcolumn_name(hh['column_names'][x],
                                           hh['column_units'][x],
                                           hh['column_sampling'][x]) 
                        for x in range(hh['column_count'])]
        h.append(hh)
      #
      #  extract the column numbers  
      #
      colnum=[ int(float(conf[x])) for x in colpar ]
      #
      #  for each column used (number >0 ) get the 
      #  corresponding name from each file header 
      #  and count how many different names we get
      #
      colnam=[None]*len(colnum)
      for i in range(len(colnum)):
        if colnum[i] > 1:
          try:
            colnams=set(hh['dbcolumn'][colnum[i]-1] for hh in h)
          except:
            logging.error('column "{:s}" ({:d}) is missing in one or more files'.format(
              colpar[i],i+1,))
            raise ValueError
          if len(colnams)>1 :
            logging.error('column "{:s}" ({:d}) has different names : {:s}'.format(
              colpar[i],i+1,', '.join(colnams)))
            raise ValueError
          elif len(colnams) != 1:
            logging.error('column "{:s}" ({:d}) not found in any file'.format(
                           colpar[i],colnum[i]))
            raise ValueError
          #
          #  if name is unique remember ist
          #
          colnam[i]=list(colnams)[0]
      #
      #  store column names in cofig
      #
      for i in range(len(colnum)):
        nampar=colpar[i].replace('_col','_nam')
        conf[nampar]=colnam[i]
        logging.debug('added to config: {:s} = {:s}'.format(nampar,colnam[i]))

  return conf        
          
# ----------------------------------------------------------------
#
#  expand start date definitions to interval times
#  return dataframe
#  
def init_intervals(conf):
  date_begin=dateutil.parser.parse(conf['DateBegin']+':00 UTC')
  date_end=dateutil.parser.parse(conf['DateEnd']+':00 UTC')
  date_intv='{:d}s'.format(int(string_to_interval(conf['AvgInterval'])))
  #
  begins=pd.date_range(start=date_begin,end=date_end,freq=date_intv,
                            closed='left')
  ends=pd.date_range(start=date_begin,end=date_end,freq=date_intv,
                            closed='right')
  r=pd.DataFrame(data={'begin':begins, 'end':ends},index=ends)
  return r

# ----------------------------------------------------------------
#
#  expand start date definitions to interval times
#  return dataframe
#  
def process_slow(conf,intervals):
  #
  # add columns to intervals frame
  #
  parnam=['slowfmt.Tref_nam','slowfmt.RelHum_nam','slowfmt.Pref_nam']
  colnam=[ conf[x] for x in parnam ]
  refnam=[ x.split('.')[1].split('_')[0] for x in parnam ]
  # 
  #
  # get rel Humidity reference data
  # 
  columns=filter(lambda x: x is not None, colnam)
  date_begin=dateutil.parser.parse(conf['DateBegin']+':00 UTC')
  date_end=dateutil.parser.parse(conf['DateEnd']+':00 UTC')
  rule='{:.0f}S'.format(string_to_interval(conf['AvgInterval']))
  logging.debug('resampling rule: {:s}'.format(rule))
  #
  # get slow data and make averages (resample)
  #
  di=ecdb.retrieve_df('tmp','slow',columns,date_begin,date_end)
  di.index=di['time']
  do=di.resample(rule=rule,how='mean',closed='left',label='right')  
  #
  # copy values to interval dataframe
  #
  for i in range(len(colnam)):
#    if colnam[i] is not None:
    logging.debug('we got a refrence column "%s"'%refnam[i])
    intervals[refnam[i]]=do[colnam[i]].values

  return intervals    
     

#
#
#
def avginterval_init(conf,interval,dat):
  pass
#    ch=.false.
#    ! conversions
#    DO n=1,nbuf
#    ! air pressure
#      IF (notnan(ec(pres,n))) THEN
#        t_pp=1000.*ec(pres,n)             ! kPa -> Pa
#        CALL log_insane('using pressure: fast'//rstr(t_pp))
#      ELSE IF (notnan(s_pp(intv))) THEN
#        t_pp=s_pp(intv)                   ! in Pa
#        CALL log_insane('using pressure: slow'//rstr(t_pp))
#      ELSE
#        t_pp=nan
#        CALL log_insane('using pressure: nan'//rstr(t_pp))
#      END IF
#    ! dry air density
#      IF (notnan(s_pp(intv)).AND.notnan(s_tc(intv))) THEN
#        rho=s_pp(intv)/(287*(273.15+s_tc(intv))) ! p in Pa
#        CALL log_insane('using temperature: slow'//rstr(rho))
#      ELSE IF (notnan(s_pp(intv)).AND.notnan(ec(ts,n))) THEN
#        rho=s_pp(intv)/(287*(273.15+ec(ts,n)))  ! p in Pa
#        CALL log_insane('using temperature: fast'//rstr(rho))
#      ELSE
#        rho=nan
#        CALL log_insane('using density: nan'//rstr(rho))
#      END IF
#
#    ! specific humidity
#      IF (notnan(ec(h2o,n)).AND.notnan(rho)) THEN
#        qec(n)=(ec(h2o,n)*0.001/rho)
#        CALL log_insane('using h2o: fast'//rstr(qec(n)))
#      ELSE
#        qec(n)=nan
#        CALL log_insane('using h2o: nan'//rstr(qec(n)))
#      END IF
#    ! specific co2 concentration
#      IF (notnan(ec(co2,n)).AND.notnan(ec(ts,n))) THEN
#        ppm(n)=(ec(co2,n)/44.)*8.314 *(ec(ts,n)+273.15)/(t_pp/1000.)
#    !             c02/44 in g, pres in kPa (pa/1000)=> ppm in 10^-6 aka umol/mol
#        CALL log_insane('using co2: fast'//rstr(ppm(n)))
#      ELSE
#        ppm(n)=nan
#        CALL log_insane('using co2: nan'//rstr(ppm(n)))
#      END IF
#    END DO
#    ! treat missing or scrambled diagnostics
#    ii=0
#    irat=0
#    meanratio=0.
#    DO n=1,nbuf
#    !       move csat quality bits left
#      IF (flag_camp_none) THEN
#    !         pretend everything is normal
#        csat(n)= 0 + MOD(nbuf,64)
#      ELSE IF (flag_camp_ex) THEN
#        IF (csat(n) <= 4096) THEN
#          csat(n)=csat(n)*4096+MOD(nbuf,64)
#        ELSE
#          CALL log_error('CSAT3 flags NOT scrambled by the'//  &
#              'example program, remove directive to unscramble')
#          STOP
#        END IF
#      END IF
#      IF (flag_irga_none) THEN
#    !           pretend everything is normal
#        irga(n)=249
#      ELSE IF (flag_irga_est) THEN
#    !         flag unrealitsic humidities
#        IF (notnan(s_qf(intv)).AND.notnan(qec(n))) THEN
#          ratio=qec(n)/s_qf(intv)
#          meanratio=meanratio+ratio
#          irat=irat+1
#        ELSE
#          ratio=nan
#        END IF
#        IF (isnan(ec(h2o,n)).OR.isnan(ec(co2,n)) .OR.(notnan(ratio)  &
#              .AND.(ratio < 0.75.OR.ratio > 1.5))) THEN
#    !            CALL log_info(rho,s_qf(k),q,pres(n),s_pp(k))
#          irga(n)=0
#          ii=ii+1
#        ELSE
#          irga(n)=240
#        END IF
#      END IF
#    END DO
#    IF (flag_irga_est) THEN
#      IF (irat > 0) THEN
#        meanratio=meanratio/REAL(irat)
#      ELSE
#        meanratio=0.
#      END IF
#      IF (ii > 0) THEN
#        CALL log_verbose('mean q ratio '//rstr(meanratio)// &
#                      '   '//istr(ii)//' irga flagged')
#      END IF
#    END IF

def avginterval_qc_raw(conf):
  #
  disable=conf['QCdisable'].split()
  # Quality checks:
  # letter mark tests after Vickers & Mahrt
  # numbers mark extended tests and corrections
#
#    !     time between data points
#    dt=REAL(ectime(nbuf)-ectime(1))/(1000.*REAL(nbuf))
  #
  # d. Absolute limits
  if not 'lim' in disable:
    pass
#      CALL qclimit (ec(ux,:),ec(uy,:),ec(uz,:) ,ec(ts,:),qec,ppm,mxrec,nbuf  &
#          ,limu,limw,limtl,limth,limql,limqh,limcl,limch ,flag(1:6,lim))
#    ELSE
#      flag(:,lim)=0
#    END IF
#    !     a. Spikes
#    IF (.NOT.disable(spk)) THEN
#      wid=INT(REAL(l1)/dt)
#      DO v=1,nval
#        tmpec=ec(v,:)
#        CALL qcspike(tmpec,mxrec,nbuf,wid,spth,spin,spco,spcr,spfill  &
#            ,qm(v,qmspk),flag(v,spk))
#        IF (despike == spk) THEN
#          DO i=1,nbuf
#            IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
#          END DO
#          ec(v,:)=tmpec
#        END IF
#      END DO
#    ELSE
#      flag(:,spk)=0
#      qm(:,qmspk)=nan
#    END IF
#    !     9. Spikes based on change rate
#    IF (.NOT.disable(spk)) THEN
#      mrate(1)=chr_u
#      mrate(2)=chr_u
#      mrate(3)=chr_w
#      mrate(4)=chr_t
#      mrate(5)=chrh2o
#      mrate(6)=chrco2
#      mrate(7)=chrpres
#      DO v=1,nval
#        IF (notnan(mrate(v))) THEN
#          tmpec=ec(v,:)
#          CALL qcratespike (tmpec,mxrec,nbuf,mrate(v),chrcr,spfill  &
#              ,qm(v,qmrat),qm(v,qmcsp),flag(v,chr))
#          IF (despike == chr) THEN
#            DO i=1,nbuf
#              IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
#            END DO
#            ec(v,:)=tmpec
#          END IF
#        ELSE
#          qm(v,qmrat)=0.
#          qm(v,qmcsp)=0.
#        ENDIF
#      END DO
#    END IF
#    !     10. Spikes based on median absolute deviation
#    IF (.NOT.disable(mad)) THEN
#      DO v=1,nval
#        tmpec=ec(v,:)
#        CALL qcmadspike (tmpec,mxrec,nbuf,mader,madth,madcr,spfill  &
#            ,qm(v,qmmsp),flag(v,mad))
#        IF (despike == mad) THEN
#          DO i=1,nbuf
#            IF (ec(v,i) /= tmpec(i)) ch(v,i)=.true.
#          END DO
#          ec(v,:)=tmpec
#        END IF
#      END DO
#    ELSE
#      flag(:,mad)=0
#    END IF
#    !     b. Amplitude Resolution
#    IF (.NOT.disable(res)) THEN
#      wid=widampres
#      DO v=1,6
#        CALL qcampres(ec(v,:),mxrec,nbuf,wid,mxem ,qm(v,qmebi),flag(v,res))
#      END DO
#    ELSE
#      flag(:,res)=0
#      qm(:,qmebi)=nan
#    END IF
#    !     c. Dropouts
#    IF (.NOT.disable(drp)) THEN
#      wid=widdropout
#      DO v=1,6
#        CALL qcdropout(ec(v,:),mxrec,nbuf,wid,maxcon1,maxcon2  &
#            ,qm(v,qmcon),flag(v,drp))
#      END DO
#    ELSE
#      flag(:,drp)=0
#      qm(:,qmcon)=nan
#    END IF
#    !     e. Higher Moments
#    IF (.NOT.disable(mom)) THEN
#      DO v=1,6
#        CALL qchimom(ec(v,:),mxrec,nbuf,maxskew,minkurt,maxkurt  &
#            ,qm(v,qmskw),qm(v,qmkrt),flag(v,mom))
#      END DO
#    ELSE
#      flag(:,mom)=0
#      qm(:,qmskw)=nan
#      qm(:,qmkrt)=nan
#    END IF
#    !     13. Higher moments compared to beta distribution
#    IF (.NOT.disable(bet)) THEN
#      DO v=1,6
#        CALL qcbeta(ec(v,:),mxrec,nbuf,bettol,(betdet /= 0)  &
#            ,qm(v,qmbdv),partmp,flag(v,bet))
#        qm(v,qmbpp)=partmp(1)
#        qm(v,qmbpq)=partmp(2)
#        qm(v,qmbpi)=partmp(3)
#        qm(v,qmbpx)=partmp(4)
#      END DO
#    ELSE
#      flag(:,bet)=0
#      qm(:,qmbdv)=nan
#      qm(:,qmbpp)=nan
#      qm(:,qmbpq)=nan
#      qm(:,qmbpi)=nan
#      qm(:,qmbpx)=nan
#    END IF
#    !     h. Lag correlation
#    IF (.NOT.disable(lag)) THEN
#      wid=INT(REAL(l2)/dt)
#      CALL qclagcor (ec(h2o,:),ec(uz,:),mxrec,nbuf,wid ,qm(1,qmlag),flag(1,lag))
#      flag(2:nval,lag)=flag(1,lag)
#      qm(2:6,qmlag)=qm(1,qmlag)
#    ELSE
#      flag(:,lag)=0
#      qm(:,qmlag)=nan
#    END IF
#    !     i. covariance maximization by lag correction
#    IF (.NOT.disable(cmx)) THEN
#      qm(:,qmcmx)=nan
#      wid=INT(REAL(l2)/(REAL(invtime(2)-invtime(1)) /(1000.*REAL(nbuf))))
#      CALL dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,poshyg  &
#          ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(h2o,:),qm(h2o,qmcmx))
#      CALL dolagcor(ec(ux,:),ec(uy,:),ec(uz,:),posson,posco2  &
#          ,uyaw,xyaw,mxrec,nbuf,wid,dt,ec(co2,:),qm(co2,qmcmx))
#    END IF
#    !     16. Fraction of surviving data
#    IF (.NOT.disable(srv)) THEN
#      DO v=1,6
#        surv=REAL(nbuf-count(ch(v,1:nbuf)))/REAL(nbuf)
#        flag(v,srv)=0
#        IF (surv < msurv1) flag(v,srv)=1
#        IF (surv < msurv2) flag(v,srv)=2
#        qm(v,qmsrv)=surv
#      END DO
#    ELSE
#      flag(:,vst)=0
#      qm(:,qmvst)=nan
#    END IF
#    !     f. Discontinuities
#    IF (.NOT.disable(dis)) THEN
#      wid=INT(REAL(l1)/dt)
#      DO v=1,6
#        CALL qcdisco(ec(v,:),mxrec,nbuf,wid ,qm(v,qmtrs),qm(v,qmvrn),flag(v,dis))
#      END DO
#    ELSE
#      flag(:,dis)=0
#      qm(:,qmtrs)=nan
#      qm(:,qmvrn)=nan
#    END IF
#    !     g. Nonsationarity
#    IF (.NOT.disable(nst)) THEN
#      hdi=90.
#      CALL qcnonstat (ec(ux,:),ec(uy,:),hdi,mxrec,nbuf,minred,maxrn  &
#          ,qm(1,qmred),qm(1,qmrnu),qm(1,qmrnv),qm(1,qmrns) ,flag(1,nst))
#      flag(2:6,nst)=flag(1,nst)
#      DO v=qmred,qmrns
#        qm(2:6,v)=qm(1,v)
#      END DO
#    ELSE
#      flag(:,nst)=0
#      DO v=qmred,qmrns
#        qm(:,v)=nan
#      END DO
#    END IF
#    !     11. Stationarity following Foken & Wichura
#    IF (.NOT.disable(fws)) THEN
#      DO v=1,6
#        IF (v /= 3) CALL qcfwstat (ec(uz,:),ec(v,:),mxrec,nbuf,fwsub  &
#            ,fwlim1,fwlim2 ,qm(v,qmfwd),flag(v,fws))
#      END DO
#    ELSE
#      flag(:,fws)=0
#      qm(:,qmfwd)=nan
#    END IF
#    !     12. Stationarity from flux by linear trend
#    IF (.NOT.disable(cot)) THEN
#      DO v=4,6
#        CALL qccotrend (ec(uz,:),ec(v,:),mxrec,nbuf,cotlimit  &
#            ,qm(v,qmtrd),flag(v,cot))
#      END DO
#    ELSE
#      flag(:,cot)=0
#      qm(:,qmtrd)=nan
#    END IF
#    !     14. Stationarity of variance
#    IF (.NOT.disable(vst)) THEN
#      wid=INT(REAL(l1)/dt)
#      DO v=1,6
#        CALL qcvarstat (ec(v,:),mxrec,nbuf,wid,vstlim ,qm(v,qmvst),flag(v,vst))
#      END DO
#    ELSE
#      flag(:,vst)=0
#      qm(:,qmvst)=nan
#    END IF
#    !     15. turbulent fraction
#    IF (.NOT.disable(ftu)) THEN
#      wid=INT(REAL(lf)/dt)
#      DO v=1,6
#        IF (v /= 3) CALL qcfturb (ec(uz,:),ec(v,:),mxrec,nbuf,wid  &
#            ,ftmin1,ftmin2 ,qm(v,qmftu),flag(v,ftu))
#      END DO
#    ELSE
#      flag(:,ftu)=0
#      qm(:,qmftu)=nan
#    END IF
#
#!     replace nan by special value, if wanted
#    IF (.NOT.isnan(outnan)) THEN
#      DO icol=1,nval
#        DO j=1,nbuf
#          IF (isnan(ec(icol,j))) ec(icol,j)=outnan
#        END DO
#      END DO
#      CALL log_verbose('nan replaced by '//rstr(outnan))
#    END IF

# ----------------------------------------------------------------
#
def process_avginterval(args):
  #
  # unpack arguments
  conf,interval=args
  #
  # print interval
  logging.debug('process {:s} -- {:s}'.format(
                 str(interval['begin']),str(interval['end'])))
  #
  # get columns 
  var=['U','V','W','Tsonic','Tcouple','Humidity','CO2',
       'Press','diag','agc']
  parnam={ x:'fastfmt.'+x+'_nam' for x in var }
  colnam={ x:conf[parnam[x]] for x in var }
  #
  # internal / netcdf variable names
  varnam={ x:x+'_var' for x in var }
  timnam=['Hourmin_var','Doy_var','sec_var']
  #
  # get the data
  getcols=[colnam[x] for x in var if not colnam[x] is None]
  dat=ecdb.retrieve_df('tmp','fast',
                       columns=getcols,
                       tbegin=interval['begin'],
                       tend=interval['end'])
  logging.debug('got {:d} data'.format(len(dat.index)))
    

# ----------------------------------------------------------------
#
def process_fast(conf,intervals):
  #
  # define number of threads
  #
  nproc=conf['nproc']
  logging.info('starting {:d} parallel processes'.format(nproc))
  if nproc==0:
    pool = Pool()
  elif nproc>1:
    pool = Pool(nproc)
  #
  # pack arguments and run thread(s)
  #  
  args=[(conf,x) for x in intervals.to_dict(orient='rows')]
#  print (type(args))
#  print (type(args[0]))
#  print (args[0])
  if nproc == 1:
    #
    # execute serial
    for a in args:
      process_avginterval(a)
  else:
    #
    # execute parallel
    pool.map(process_avginterval,args)

# ----------------------------------------------------------------
#
#  read the raw data into sqlite database
#  
def read_raw_data(conf):
  nproc=conf['nproc']
  # default -- toa5
  if 'RawFormat' not in conf or conf['RawFormat']=='toa5':
    for ff in [conf['RawFastData'],conf['RawSlowData']]:
      fn=ff.split()
      if len(fn) > 0:
        infiles=[os.path.join(conf['RawDir'],x) for x in fn]
        ecdb.ingest(infiles,nproc=nproc,station_name='tmp',table_name='fast')
    infiles=[os.path.join(conf['RawDir'],x) for x in conf['RawSlowData'].split()]
    nproc=conf['nproc']
    ecdb.ingest(infiles,nproc=nproc,station_name='tmp',table_name='slow')
  else:
    logging.critical('RawFormat "{:s}" not implemented'.format(conf['RawFormat']))
    raise ValueError

## ----------------------------------------------------------------
#
#  main routine
#  
def main(conf):

  #
  # auto-select number of threads
  conf['nproc']=1
  
  conf=check_raw_columns(conf)  

  read_raw_data(conf)
 
  if conf['DateBegin']=='' or conf['DateEnd']=='':
    time_range=ecfile.get_time_range(conf['RawDir'],conf['RawFastData'].split())
    if conf['DateBegin']=='':
      conf['DateBegin']=time_range[0].strftime('%Y-%m-%d %H:%M')
    if conf['DateEnd']=='':
      conf['DateEnd']=time_range[1].strftime('%Y-%m-%d %H:%M')
    logging.info('auto-detected time range  "{:s}" - "{:s}"'.format(conf['DateBegin'],conf['DateEnd']))
  else:
    logging.info('requested data time range "{:s}" - "{:s}"'.format(conf['DateBegin'],conf['DateEnd']))
    

  intervals=init_intervals(conf)      

  intervals=process_slow(conf,intervals)
  
  intervals=process_fast(conf,intervals)
    
 
#  ! loop intervals
#    ! determine if interval requires a new output file:
#    ! construct create name

#----------------------------------------------------------------
#
# user interface
#
def user_interface():
  parser = argparse.ArgumentParser(
    description='EC-PeT Preprocessor')
  parser.add_argument(dest='conf', metavar='FILE',
                     help='use configuration file FILE')
  verb=parser.add_mutually_exclusive_group()
  verb.add_argument('-v', dest='verbose', action='count'
            ,help='increase output verbosity (i.e. debug level)')
  verb.add_argument('-q', dest='quiet', action='count'
            ,help='decrease output verbosity')
  args = parser.parse_args()

  logging_levels=[logging.CRITICAL,logging.ERROR,logging.WARNING,
                  logging.NORMAL,logging.INFO,logging.DEBUG,logging.INSANE]
  logging_numeric=logging_levels.index(logging.NORMAL)
  if args.verbose != None:
    logging_numeric=min(len(logging_levels)-1, logging_numeric+args.verbose)
  elif args.quiet != None:
    logging_numeric=max(0, logging_numeric-args.quiet)
  logging.root.setLevel(logging_levels[logging_numeric])
  logging.normal('logging level: {:s}'.format(logging.getLevelName(logging.root.getEffectiveLevel())))
  #
  logging.normal('')
  logging.normal('EC-PeT Prepropressor')
  logging.normal('(c) 2018- Clemens Druee, Umweltmeteorologie, Uni Trier')
  logging.normal('')
  logging.normal('logging level: {:s}'.format(logging.getLevelName(logging.root.getEffectiveLevel())))
  #
  conf_current=ecconfig.read_file(args.conf)
  conf_default=ecconfig.read_file(ecconfig.default())
  conf = ecconfig.complete(conf_default,conf_current)
  #
  logging.normal('performing basic check of configuration')
  ecconfig.check_basic(conf)
  #
  # run main routine
  logging.info('calling main routine')
  main(conf)
  
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
  #
  #
  user_interface()
