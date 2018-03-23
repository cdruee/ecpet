# -*- coding: utf-8 -*-


import argparse
#import datetime as dt
import dateutil.parser
#import pytz
#import io,sys
#import re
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
import ecfile
import ecconfig 
import ecdb
import ecutils as ec
import ecqc as qc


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
         [ec.sccprefix+ec.refstem[x]+'_col' for x in ec.refvar],
        ],
        ['RawFastData',
         [ec.fccprefix+ec.stem[x]+'_col' for x in ec.var],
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
  date_intv='{:d}s'.format(int(ec.string_to_interval(conf['AvgInterval'])))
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
  # construct names
  #
  # names of config tokens
  parnam={x:ec.sccprefix+ec.refstem[x]+'_nam' for x in ec.refvar}
  # values of config tokens
  colnam={ x:conf[parnam[x]] for x in ec.refvar }
  # 
  #
  # get slow data
  # 
  columns=filter(lambda x: x is not None, colnam.values())
  date_begin=dateutil.parser.parse(conf['DateBegin']+':00 UTC')
  date_end=dateutil.parser.parse(conf['DateEnd']+':00 UTC')
  di=ecdb.retrieve_df('tmp','slow',columns,date_begin,date_end)
  di.index=di['time']
  #
  # make averages (resample)
  #
  rule='{:.0f}S'.format(ec.string_to_interval(conf['AvgInterval']))
  logging.debug('resampling rule: {:s}'.format(rule))
  do=di.resample(rule=rule,how='mean',closed='left',label='right')  
  #
  # copy values to interval dataframe
  #
  for v in ec.refvar:
    if colnam[v] is not None:
      logging.debug('we got a refrence column "%s"'%ec.refstem[v])
      intervals[v]=do[colnam[v]].values
      if v=='pp':
        intervals['s_pp']=intervals['pp']*100.              # hPa -> Pa
      elif v=='tc':
        intervals['s_tc']=intervals['tc']
      elif v=='rf':
        est=100.*6.112*np.exp(17.62*intervals['s_tc']/
                              (243.12 + intervals['s_tc'])) # Pa
        e=est*intervals['rf']/100                          # % -> Pa
        intervals['s_qf']=0.622*e/intervals['s_pp']
  return intervals    
     

#
#
#
def qc_raw_init(conf,interval,dat):
  #
  # conversions
  #
  # fill nan values pressure
  if not dat['pres'].isnull().all():
    t_pp=dat['pres'].interpolate('linear') * 1000.        # kPa -> Pa
    logging.insane('using pressure: fast')
  elif not pd.isnull(interval['pp']):
    t_pp=pd.Series(interval['pp'],dat.index)            # Pa
    logging.insane('using pressure: slow')
  else:
    t_pp=pd.Series(np.nan,dat.index) 
    logging.insane('using pressure: nan')
  #
  # fill nan values temperature
  if not dat['tcoup'].isnull().all():
    t_tc=dat['tcoup'].interpolate('linear')               # C
    logging.insane('using temperature: fast Thermometer')
  elif not dat['ts'].isnull().all():
    t_tc=dat['ts'].interpolate('linear')                  # C
    logging.insane('using temperature: fast Sonic')
  elif not pd.isnull(interval['tc']):
    t_tc=pd.Series(interval['tc'],dat.index)            # Pa
    logging.insane('using temperature: slow')
  else:
    t_tc=pd.Series(np.nan,dat.index) 
    logging.insane('using temperature: nan')
  #
  # dry air density
  rho=t_pp/(ec.r_l*(ec.Kelvin+t_tc))               # kg/m^3
  #
  # specific humidity
  dat['qec']=dat['h2o']*0.001/rho                  #  mg/m^3   -> g/kg      
  #
  # specific co2 concentration
  dat['ppm']=(dat['co2']/44.)*8.314 *(t_tc+273.15)/(t_pp/1000.)
  #  c02/44 in g, pres in kPa (pa/1000)=> ppm in 10^-6 aka umol/mol

  #
  # treat missing or scrambled diagnostics
  if conf[ec.fccprefix+ec.stem['diag_csat']+'_nam'] is None :
    #  pretend everything is normal
    dat['diag_csat']=np.remainder(np.arange(len(dat.index)),64)
  elif 'Campbell' in conf['Qflags']:
    logging.info('expect CSAT diag to be scrambled by Campbell')
    if (dat['diag_csat'] <= 4096).all():
      #   move csat quality bits left
      dat['diag_csat']=( dat['diag_csat']*4096 +
                         np.remainder(np.arange(len(dat.index)),64) )
    else:
      logging.critical('CSAT3 flags NOT scrambled by the'+
              'example program, remove directive to unscramble')
      raise ValueError
  if conf[ec.fccprefix+ec.stem['diag_irga']+'_nam'] is None :
    # pretend everything is normal
    dat['diag_irga']=249
  elif 'noirga' in conf['Qflags']:
    # pretend everything is normal
    dat['diag_irga']=249
    # flag unrealitsic humidities
    ratio=dat['qec']/interval['s_qf']
    dat.loc[(ratio < 0.75)|(ratio > 1.5),'diag_irga']=0
    logging.info('mean q ratio {:f}, irga flagged {:f}'.format(
      np.mean(ratio),(dat.loc[:,'diag_irga']==0).count()))
  return interval

def qc_raw_run(conf,interval,dat):
  #
  # get config values
  #
  disable=conf['QCdisable'].split()
  despike=conf['Despiking']
  #  
  # create data frame of same dimesion as dat
  # to record which values have changed
  ch=pd.DataFrame(False,columns=dat.columns,index=dat.index)  
  
  # Quality checks:
  # letter mark tests after Vickers & Mahrt
  # numbers mark extended tests and corrections
  #
  # time between data points
  dt=(dat['time'].iloc[-1]-dat['time'].iloc[0]).total_seconds()/float(len(dat.index))
  #

  # d. Absolute limits
  if not 'lim' in disable:
    flags=qc.limit (conf,dat)
    for k in flags:
      interval[k]=flags[k]

  # a. Spikes
  if not 'spk' in disable:
    flags,qms,dout=qc.vmspike(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]
    if despike == 'spk':
      desp=dout
      del doutmaxcon

  # 9. Spikes based on change rate
  if not 'chr' in disable:
    flags,qms,dout=qc.ratespike(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]
    if despike == 'chr':
      desp=dout
      del dout

  # 10. Spikes based on median absolute deviation
  if not 'mad' in disable:
    flags,qms,dout=qc.madspike(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]
    if despike == 'mad':
      desp=dout
      del dout

  # replace original data by despiked data of choice
  if despike in ['spk','chr','mad']:
    ch=(dat != desp)
    dat=desp

  # b. Amplitude Resolution
  if not 'res' in disable:
    flags,qms=qc.ampres(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]


  # c. Dropouts
  if not 'drp' in disable:
    flags,qms=qc.dropout(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # e. Higher Moments
  if not 'mom' in disable:
    flags,qms=qc.himom(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # 13. Higher moments compared to beta distribution
  if not 'bet' in disable:
    flags,qms=qc.beta(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # h. Lag correlation
  if not 'lag' in disable:
    flags,qms=qc.lagcor(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # i. covariance maximization by lag correction
  if not 'cmx' in disable:
    qms,dat2=qc.docovmax(conf,dat,dt)
    for k in qms:
      interval[k]=qms[k]
    # track values that have changed 
    ch = ch | (dat != dat2)
    dat=dat2
    del dat2

  # 16. Fraction of surviving data
  if not 'srv' in disable:
    flags,qms=qc.survive(conf,dat,ch)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # f. Discontinuities
  if not 'dis' in disable:
    flags,qms=qc.disco(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # g. Nonsationarity
  if not 'nst' in disable:
    flags,qms=qc.disco(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # 11. Stationarity following Foken & Wichura
  if not 'fws' in disable:
    flags,qms=qc.fwstat(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # 12. Stationarity from flux by linear trend
  if not 'cot' in disable:
    flags,qms=qc.cotrend(conf,dat)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # 14. Stationarity of variance
  if not 'vst' in disable:
    flags,qms=qc.varstat(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # 15. turbulent fraction
  if not 'ftu' in disable:
    flags,qms=qc.fturb(conf,dat,dt)
    for k in flags:
      interval[k]=flags[k]
    for k in qms:
      interval[k]=qms[k]

  # replace nan by special value, if wanted
  try:
    outnan=conf[ec.qc_prefix+'outnan']
    outnan=float(outnan)
  except:
    pass
  else:
    dat=dat.fillna(value=outnan)
    logging.info('nan replaced by {:f}'.format(outnan))

  return interval,dat

def dat_to_netcdf(conf,dat):
  import netCDF4 as nc
  #
  # assemblle variable names and units
  #
  # units
  varunit={'ux':'m/s','uy':'m/s','uz':'m/s',
      'co2':'mg/m^3','h2o':'g/m^3','ts':'C',
      'tcoup':'C',
      'diag_csat':'-','diag_irga':'-'}
  # build names of config tokens to read
  varnamkey =  {x:ec.stem[x]+'_var' for x in varunit }
  # add legacy time variables
  varunit.update({'hhmm':'-','doy':'-','sec':'-','year':'-'})
  varnamkey.update({'hhmm':'Hourmin_var', 'doy':'Doy_var', 'sec':'sec_var'})
  # read netcdf variable names from config
  varnamf={x:ecconfig.get(conf,y,kind='str') for x,y in varnamkey.items()}
  # add more legacy time variables
  varnamf.update({'year':'year'})
  #
  # file name
  ncdfpath=ecconfig.get(conf,'DatDir')
  timestr=dat.loc[0,'time'].strftime('%Y_%m_%d_%H%M')
  ncdfbase='ts_despiked_'+timestr+'.nc'
  ncdfname=os.path.join(ncdfpath,ncdfbase)
  #
  # provide new variable values
  #
#  ncvar['time']=[(x-x.YearBegin) / pd.Timedelta('1 days') for x in dat['time']]
#  ncvar['time']=dat['time']
  dat['year']=[x.year for x in dat['time']]
  dat['doy']=[x.dayofyear for x in dat['time']]
  dat['hhmm']=[x.hour * 100 + x.minute for x in dat['time']]
  dat['sec']=[float(x.second) + float(x.nanosecond) * 1.E-06  for x in dat['time']]
  #
  # open netcdf file
  #
  logging.debug('opening file {:s}'.format(ncdfname))
  ncfile = nc.Dataset(ncdfname, 'w')
  #
  # create variables
  #
  ncfile.createDimension('clock', len(dat.index))
  ncvar={}
  for k,v in varnamf.items():
    logging.insane('adding {:s} as variable "{:s}"'.format(k,v))
    # define variables: from name, type, dims
    # datatype 'f4' or 'f' (NC_FLOAT)
    ncvar[k]=ncfile.createVariable(v,'f',dimensions=('clock'))
    # assign attribute values
    ncvar[k].setncattr('units',varunit[k])
  # additional time variable, datatype 'f8' or 'd' (NC_DOUBLE)
  ncvar['time']=ncfile.createVariable('clock','d',('clock'))
  #
  # put data into variables
  #
  for k,v in varnamf.items():
    logging.insane('adding {:s} data'.format(k))
#    ncvar[k]=dat[k]
    ncfile.variables[v][:]=dat[k].values
  ncfile.variables['clock'][:]=dat['time'].values
  #
  # close file
  #
  ncfile.close()  
  
def dat_to_toa5(conf,dat):
  pass
#  #
#  # collect toa5 header info
#  #
#  header=[]
#  # read header line 1
#  header['station_name']=''
#  header['logger_name']=''
#  header['logger_serial']=''
#  header['logger_os']=''
#  header['logger_prog']=''
#  header['logger_sig']=''
#  header['table_name']=''
#  # read header line 2
#  columnnames = ['TIMESTAMP','RECORD']
#  columnnames +=[]
#  for col in columns:
#      columnnames.append(re.sub('[\(\)]','_',col))
#  header['column_count']=len(columnnames)    
#  header['column_names']=columnnames    
#  # read header line 3
#  header['column_units']=getfields(fid.readline())
#  # read header line 4
#  header['column_sampling']=getfields(fid.readline())
#
#
#
#  table_timestamp=response[0][dbcolumns.index('TIMESTAMP')]
#  table_time=d.datetime.strptime(csdb.timestamp_fill(table_timestamp)+'000','%Y-%m-%d %H:%M:%S.%f')
#  table_date=d.datetime.strftime(table_time,'%Y_%m_%d_%H%M')
#  table_year=d.datetime.strftime(table_time,'%Y')
#  #
#  # open file and write header
#  #
#  ofile=('TOA5'+'_'+header['station_name']+'.'+header['table_name']
#                +'_'+table_date+'.dat')
#  toa5_put_header(toa5_name,header)
#  # put data into file
#  with io.open(toa5_name, 'ab') as fid:
##          csvwriter = csv.writer(fid, delimiter=',', quotechar='"',
##                                 escapechar="",
##                                 quoting=csv.QUOTE_NONNUMERIC)
#    for row in response:
#      # actual write
## why unicode?
##            csvwriter.writerow([unicode(f) for f in row]) 
#      # format fields
#      fields=[cs_style(f) for f in row]
#      linesep='\r\n'
#      fid.write(','.join(fields)+linesep)

#
#!     ! TOA5 output for despiked data
#      CALL get_lun(toafid)
#      OPEN(toafid, &
#           FILE=trim(dpath)//'/'//trim(ofname(ofidx(intv)))//'.toa5', &
#           STATUS='old', POSITION='append')
#      DO j=1,nbuf
#        outstr=','
#        ptr=len_trim(outstr)+1
#        WRITE (outstr(ptr:LEN(outstr)),*) irec(j)
#        DO icol=1,7
#          ptr=len_trim(outstr)+1
#          IF (isnan(ec(icol,j))) THEN
#            WRITE(outstr(ptr:LEN(outstr)),'(a)') ',"NAN"'
#          ELSE
#            WRITE(outstr(ptr:LEN(outstr)),'(a1,f16.6)') ',',ec(icol,j)
#          END IF
#        END DO
#        ptr=len_trim(outstr)+1
#        WRITE (outstr(ptr:LEN(outstr)),*) ',',csat(j)
#        ptr=len_trim(outstr)+1
#        WRITE (outstr(ptr:LEN(outstr)),*) ',',irga(j)
#        ptr=1
#        DO WHILE (ptr < len_trim(outstr))
#          IF (outstr(ptr:ptr) == ' ') THEN
#            outstr(ptr:(len_trim(outstr)))  &
#                =outstr((ptr+1):len_trim(outstr))//' '
#          ELSE
#            ptr=ptr+1
#          END IF
#        END DO
#        WRITE (toafid,'(''"'',A22,''"'',A)') timestr(ectime(j)),trim(outstr)
#      END DO ! j=1,nbuf
#      CLOSE (toafid)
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
  parnam={ x:'fastfmt.'+ec.stem[x]+'_nam' for x in ec.var }
  colnam={ x:conf[parnam[x]] for x in ec.var }
  #
  # internal / netcdf variable names
  #varnam={ x:x+'_var' for x in var }
  #timnam=['Hourmin_var','Doy_var','sec_var']
  #
  # get the data
  getcols=[colnam[x] for x in ec.var if not colnam[x] is None]
  dat=ecdb.retrieve_df('tmp','fast',
                       columns=getcols,
                       tbegin=interval['begin'],
                       tend=interval['end'])
  logging.debug('got {:d} data'.format(len(dat.index)))
  #
  # rename columns to ec.var names
  logging.insane('got columns :'+', '.join(dat.columns))
  dat.rename(columns={colnam[x]:x for x in ec.var if not colnam[x] is None},
             inplace=True)
  for x in ec.var:
    if colnam[x] is None:
      dat[x]=np.nan
  logging.insane('to columns :'+', '.join(dat.columns))
  #
  # run qc tests
  interval=qc_raw_init(conf,interval,dat)
  interval,dat=qc_raw_run(conf,interval,dat)
  #
  # write dat !!!
  dat_to_netcdf(conf,dat)
  
  return interval
 

# ----------------------------------------------------------------
#
def process_fast(conf,intervals):
  #
  # add colums for test flags
  #
  for v in ec.metvar:
    for t in ec.tst:
      nam='_'.join([ec.val[v],t])
      intervals[nam]=0
  #
  # add colums for quality measures
  #
  for v in ec.metvar:
    for q in ec.qmn:
      nam='_'.join([ec.val[v],q])
      intervals[nam]=np.nan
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
    results=[]
    for a in args:
      result=process_avginterval(a)
      results.append(result)
  else:
    #
    # execute parallel
    results = pool.map(process_avginterval,args)
  #
  # convert results into dataframe
  intervals_out = pd.DataFrame.from_records(results)
  
  return intervals_out
    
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

  #ecdb.dbfile=os.path.join([ecconfig.get(conf,'DatDir'),'database.sqlite'])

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

#CALL get_lun(intfid)
#OPEN(intfid,FILE=trim(ppath)//'/'//trim(intname),STATUS='replace')
#WRITE (intfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2', 'q p_pa ncfile imedfile'
#CALL get_lun(flgfid)
#OPEN(flgfid,FILE=trim(opath)//'/'//trim(flgname),STATUS='replace')
#WRITE (flgfid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',  &
#    ((val(iv)//'_'//tst(it),iv=1,nval),it=1,ntst),  &
#    ((val(iv)//'_'//qmn(it),iv=1,nval),it=1,nqm)
  
 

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
