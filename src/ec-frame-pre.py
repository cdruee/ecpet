#!/usr/bin/python
# -*- coding: utf-8 -*-


import argparse
import dateutil.parser
import io
import os
import numpy as np
import pandas as pd
from multiprocessing import Pool
import netCDF4 as nc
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
logging.basicConfig(format="%(levelname)s:%(funcName)s:%(message)s")
#
# import common modules
#
import ecfile
import ecconfig 
import ecdb
import ecpack
import ecncdf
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
  di=ecdb.retrieve_df('raw','slow',columns,date_begin,date_end)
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
  intervals['s_pp']=np.nan
  intervals['s_tc']=np.nan
  intervals['s_qf']=np.nan
  intervals['s_rhov']=np.nan
  for v in ec.refvar:
    if colnam[v] is not None:
      logging.debug('we got a refrence column "%s"'%ec.refstem[v])
      if v=='pp':
        intervals['s_pp']=do[colnam[v]].values*100.         # hPa -> Pa
      elif v=='tc':
        intervals['s_tc']=do[colnam[v]].values              # °C
      elif v=='rf':
        est=100.*6.112*np.exp(17.62*intervals['s_tc']/
                              (243.12 + intervals['s_tc'])) # Pa
        e=est*intervals['rf']/100                          # % -> Pa
        intervals['s_rhov']=e/(ec.r_v*
                               (ec.Kelvin+intervals['s_tc']))  # Pa -> kg m^{-3}
        intervals['s_qf']=0.622*e/intervals['s_pp']        # Pa -> kg/kg
      else:
        intervals[v]=do[colnam[v]].values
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
    t_pp=pd.Series(interval['pp'],dat.index) * 100.       # hPa -> Pa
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
    flags,qms=qc.nonstat(conf,dat,dt)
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


  return interval,dat

def dat_to_netcdf(conf,dat):
  logging.insane('start writing to netcdf file')
  # read netcdf variable names from config
  varnamf={x:ecconfig.get(conf,y,kind='str') for x,y in ec.intnamkey.items()}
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
  dat['clock']=[float(x.hour)*1. + float(x.minute)/100. + 
                float(x.second)/(100.*60.) + 
                float(x.nanosecond)/(100.*3600.) for x in dat['time'] ]
  # replace nan by special value, if wanted
  try:
    outnan=conf[ec.qc_prefix+'outnan']
    outnan=float(outnan)
  except:
    pass
  else:
    dat=dat.fillna(value=outnan)
    logging.info('nan replaced by {:f}'.format(outnan))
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
    ncvar[k].setncattr('units',ec.intunit[k])
  # additional time variable, datatype 'f8' or 'd' (NC_DOUBLE)
  ncvar['time']=ncfile.createVariable('clock','d',('clock'))
  #
  # put data into variables
  #
  for k,v in varnamf.items():
    logging.insane('adding {:s} data'.format(k))
#    ncvar[k]=dat[k]
    ncfile.variables[v][:]=dat[k].values
  ncfile.variables['clock'][:]=dat['clock'].values
  #
  # close file
  #
  ncfile.close()
  
  logging.insane('done writing to netcdf file')
  return ncdfname
  
def dat_to_toa5(conf,dat):
  logging.insane('start writing to toa5 file')
  # read variable names from config
  varnamf={x:ecconfig.get(conf,y,kind='str') for x,y in ec.intnamkey.items()}
  # replace nan by special value, if wanted
  try:
    outnan=conf[ec.qc_prefix+'outnan']
    outnan=float(outnan)
  except:
    pass
  else:
    dat=dat.fillna(value=outnan)
    logging.info('nan replaced by {:f}'.format(outnan))
  #
  # collect toa5 header info
  #
  header={}
  # read header line 1
  header['station_name']='ts'
  header['logger_name']=''
  header['logger_serial']=''
  header['logger_os']=''
  header['logger_prog']=''
  header['logger_sig']=''
  header['table_name']='despiked'
  # read header line 2
  fields = ['TIMESTAMP','RECORD']+[varnamf[x] for x in ec.var]
  header['column_count']=len(fields)    
  header['column_names']=fields    
  # read header line 3
  fields = ['TS','RN']+[ec.intunit[x] for x in ec.var]
  header['column_units']=fields
  # read header line 4
  fields = ['','']+['']*len(ec.var)
  header['column_sampling']=fields

  table_time=dat.loc[0,'time']
  table_date=table_time.strftime('%Y_%m_%d_%H%M')
  #
  # open file and write header
  #
  toa5base=('TOA5'+'_'+header['station_name']+'.'+header['table_name']
                +'_'+table_date+'.dat')
  toa5path=ecconfig.get(conf,'DatDir')
  toa5name=os.path.join(toa5path,toa5base)

  logging.insane('writing header to toa5 file: '+toa5name)
  ecfile.toa5_put_header(toa5name,header)

  # put data into file
  logging.insane('writing data   to toa5 file: '+toa5name)
  rn=0
  with io.open(toa5name, 'ab') as fid:
    for v in dat.to_dict(orient='rows'):
      rn+=1
      # format fixed (first two fields)
      fields=[ecfile.cs_style(v['time'].strftime('%Y-%m-%d %H:%M:%S.%f')),
              str(rn)]
      # format data fields
      fields+=[ecfile.cs_style(v[x])  for x in ec.var]
      linesep='\r\n'
      fid.write(','.join(fields)+linesep)

  logging.insane('done writing to toa5 file')
  return toa5name
  
# ----------------------------------------------------------------
#
def process_fast_interval(args):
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
  # get the data
  getcols=[colnam[x] for x in ec.var if not colnam[x] is None]
  dat=ecdb.retrieve_df('raw','fast',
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
  # write processed raw data
  pof=ecconfig.get(conf,'PreOutFormat')
  if pof=='NetCDF':
    ncfile=dat_to_netcdf(conf,dat.copy())
  elif pof=='TOA5':
    ncfile=dat_to_toa5(conf,dat.copy())
  else:
    ncfile=''
  interval['ncfile']=os.path.basename(ncfile)

  #
  # calibrate and store mean values
  #
# ??? should be done before QC but is done here for
#     backward consistency
  #
  #C Apply gain and offset given in calibration file
  dat=ecpack.convert(conf,dat)
  #
  #C Do calibration
  # i.e. do Devic-specific corrections
  logging.debug('calibrating values')
  cal=ecpack.calibrat(conf,dat,interval['s_pp'],tref=interval['s_tc'])
  #
  # add calibrated averages to intervals dataframe
  logging.debug('got calibrated values '+','.join(cal.columns))
  for v in cal.columns:
    if v not in ['TIMESTAMP','RECORD','diag_csat','diag_irga','time']:
      akey='_'.join(['f',v])
      logging.insane('adding calibrated mean: '+akey)
      interval[akey]=cal[v].mean(skipna=True)

  #
  # store processed & calibrated raw data
#  pof=ecconfig.get(conf,'PreOutFormat')
#  if pof in ['NetCDF','TOA5']:
#    pass
#  else:
  ecdb.ingest_df(dat,station_name='raw',table_name='fast')
  ecdb.ingest_df(cal,station_name='calib',table_name='fast')

  # print interval
  logging.debug('done    {:s} -- {:s}'.format(
                 str(interval['begin']),str(interval['end'])))
  return interval
 

# ----------------------------------------------------------------
#
def process_fast(conf,intervals):
  logging.debug('start processing "fast" data')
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
  # add colums for quality measures
  #
  intervals['ncfile']=''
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
  if nproc == 1:
    #
    # execute serial
    results=[]
    for a in args:
      result=process_fast_interval(a)
      results.append(result)
  else:
    #
    # execute parallel
    results = pool.map(process_fast_interval,args)
  #
  # convert results into dataframe
  intervals_out = pd.DataFrame.from_records(results)
  
  logging.debug('done processing "fast" data')
  return intervals_out

# ----------------------------------------------------------------
#
#  write interval file
#  
def intervals_to_file(conf,intervals):
  #
  # get file name from config
  #
  interpath=ecconfig.get(conf,'Parmdir')
  interbase=ecconfig.get(conf,'InterName')
  intername=os.path.join(interpath,interbase)
  #
  # open file
  interfile=io.open(intername, 'w+')
  # write header
  interfile.write(u' doy1 h1 m1 doy2 h2 m2 q p_pa ncfile imedfile\n')
  #
  # 
  for i in intervals.to_dict(orient='rows'):
    fmt= '{:5d} {:02d} {:02d} {:5d} {:02d} {:02d} '
    fmt+='{:10.8f} {:8.1f} {:s} {:s}\n'
    line=fmt.format( 
         i['begin'].dayofyear+i['begin'].year*1000,i['begin'].hour,i['begin'].minute,
         i['end'].dayofyear+i['end'].year*1000,i['end'].hour,i['end'].minute,
         i['s_rhov'],i['s_pp'], 
         i['ncfile'],i['ncfile'].replace('.nc','.imed')
         ).replace('nan','NaN')
#    WRITE (intfid, '(2(i3.3,x,i2.2,x,i2.2,x)'//  &
#        ',f10.8,x,f8.1,x,a,x,a)') doy(invarr(1,1),invarr(2,1),invarr(3,1)),  &
#        invarr(4,1),invarr(5,1), doy(invarr(1,2),invarr(2,2),invarr(3,2)),  &
#        invarr(4,2),invarr(5,2), s_qf(intv),s_pp(intv),  &
#        trim(ofname(ofidx(intv)))//'.nc',trim(ofname(ofidx(intv)))//'.imed'
    interfile.write(unicode(line))
    
  interfile.close()
    
# ----------------------------------------------------------------
#
#  write flags1 file
#  
def flags1_to_file(conf,intervals):
  #
  # get file name from config
  #
  flag1path=ecconfig.get(conf,'Parmdir')
  flag1base='flags1.dat'
  flag1name=os.path.join(flag1path,flag1base)
  #
  flag1file=io.open(flag1name, 'w+b')
  line=(' doy1 h1 m1 doy2 h2 m2 '+
        ' '.join(['_'.join([ec.val[v],t]) for t in ec.tst for v in ec.metvar])+
        ' '.join(['_'.join([ec.val[v],q]) for q in ec.qmn for v in ec.metvar])+
        '\n'
       ) 
  flag1file.write(unicode(line))
  fmt= '{:5d} {:02d} {:02d} {:5d} {:02d} {:02d}'
  fmt+=' {:01d}'*(len(ec.metvar)*len(ec.tst))
  fmt+=' {:11.4g}'*(len(ec.metvar)*len(ec.qmn))
  fmt+='\n'
  for i in intervals.to_dict(orient='rows'):
#    for t in ec.tst:
#      for v in ec.metvar:
#        print t,v,'_'.join([ec.val[v],t]),i['_'.join([ec.val[v],t])]
#    for q in ec.qmn:
#      for v in ec.metvar:
#        print q,v,'_'.join([ec.val[v],q]),i['_'.join([ec.val[v],q])]
#    print '==='
    try:
      line=fmt.format( 
         *[i['begin'].dayofyear+i['begin'].year*1000,i['begin'].hour,i['begin'].minute,
           i['end'].dayofyear+i['end'].year*1000,i['end'].hour,i['end'].minute]+
          [ i['_'.join([ec.val[v],t])] for t in ec.tst for v in ec.metvar]+
          [ i['_'.join([ec.val[v],q])] for q in ec.qmn for v in ec.metvar]
         ).replace('nan','NaN')
    except ValueError:
      for t in ec.tst:
        for v in ec.metvar:
          key='_'.join([ec.val[v],t])
#          print(key, i[key])
#          print(' {:11.4g}'.format(i[key]))
      for q in ec.qmn:
        for v in ec.metvar:
          key='_'.join([ec.val[v],q])
#          print(key, i[key])
#          print(' {:11.4g}'.format(i[key]))
      raise ValueError
    flag1file.write(unicode(line))

  flag1file.close()

# ----------------------------------------------------------------
#
#  read the raw data into sqlite database
#  
def read_raw_data(conf):
  nproc=ecconfig.get(conf,'nproc',kind='int')
  # default -- toa5
  if ecconfig.get(conf,'RawFormat',kind='str')=='toa5':
    fd=ecconfig.get(conf,'RawDir',kind='str')
    ff=ecconfig.get(conf,'RawFastData',kind='str')
    if len(ff) > 0:
      infiles=[os.path.join(fd,x) for x in ff]
      ecdb.ingest(infiles,nproc=nproc,station_name='raw',table_name='fast')
    fs=ecconfig.get(conf,'RawSlowData',kind='str')
    if len(fs) > 0:
      infiles=[os.path.join(fd,x) for x in fs]
      ecdb.ingest(infiles,nproc=nproc,station_name='raw',table_name='slow')
  else:
    logging.critical('RawFormat "{:s}" not implemented'.format(conf['RawFormat']))
    raise ValueError

#-----------------------------------------------------------------------
#
# planarfit_angles
#
#C     Subroutine computes angles and untilt-matrix needed for
#C     tilt correction of Sonic data, using Planar Fit
#C     Method, as described in James M. Wilczak et al (2001), 'Sonic
#C     Anemometer tilt correction algorithms', Boundary Meteorology 99: 127:150
#C     References to formulae are to this article.
#C     The planar fit matrix is extended with an additional yaw-correction
#C     to turn the first coordinate into the direction of the mean wind
#C     over all runs. This extra rotation makes results from different
#C     eddy-covariance systems comparable.
#C     Furthermore, there is the option to determine a planar fit for
#C     a single run (using all individual samples within a run,
#C     rather than the mean velocities from a collection of runs as
#C     in the classic planar fit method).
#
# ec-pack name: EC_C_T01
#               EC_C_T02 (included)
#
# parameters:
#   dowbias: boolean
#     compute bias in mean vertical wind (False)
#     implies that the mean vertical wind over all
#     runs is assumed to be zero
#   singlerun: boolean
#     determine rotation for a single run
#   umean: pandas.dataframe(columns=['ux','uy','uz']
#     matrix of run mean velocity vectors
# returns:
#   apf: matrix(float(3,3))
#     the planar fit 3*3 untilt-matrix
#   alpha: np.float64
#     tiltangle alpha in degrees
#   beta: np.float64
#     tiltangle beta in degrees
#   gamma: np.float64
#     Fixed yaw-angle in degrees associated with mean over all runs
#   wbias: np.float64
#     The bias in the vertical velocity
#
def planarfit_interval(dowbias,singlerun,interval):
  #-----------------------------------------------------------------------
  logging.insane('planarfit calculation started')
#  print interval[['f_ux', 'f_uy', 'f_uz']]
  #
  # Make all sums of mean velocity components and of products of
  # mean velocity components in relation W.48
  mu,mv,mw=interval[['f_ux', 'f_uy', 'f_uz']].mean(axis=0)
  muu=(interval['f_ux']*interval['f_ux']).mean()
  mvv=(interval['f_uy']*interval['f_uy']).mean()
  muv=(interval['f_ux']*interval['f_uy']).mean()
  muw=(interval['f_ux']*interval['f_uz']).mean()
  mvw=(interval['f_uy']*interval['f_uz']).mean()

#  print ('mu,mv,mw',mu,mv,mw)
#  print ('muu,muv,muw',muu,muv,muw)
#  print ('muv,mvv,mvw',muv,mvv,mvw)
#  print ('muw,mvw,mww',muw,mvw,np.nan)

  if not singlerun:
    # determine rotation for all runs
    logging.insane('determine rotation for all runs')
    if dowbias:
      # compute bias in mean vertical wind
      logging.insane('compute bias in mean vertical wind')
      #C
      #C Make matrix in relation W.48
      #C
      #          S(1,1) = 1.D0
      #          S(1,2) = umean(1)
      #          S(1,3) = umean(2)
      #          S(2,1) = umean(1)
      #          S(2,2) = uumean(1,1)
      #          S(2,3) = uumean(1,2)
      #          S(3,1) = umean(2)
      #          S(3,2) = uumean(1,2)
      #          S(3,3) = uumean(2,2)
      s=pd.DataFrame([[   1.,  mu,  mv ],
                      [ mu, muu, muv ],
                      [ mv, muv, mvv ]])
      #C
      #C Invert this matrix
      #C
      #          CALL EC_M_InvM(S,Sinv)
      sinv=pd.DataFrame(np.linalg.pinv(s.values), s.columns, s.index)
      #C
      #C Make RHS of relation W.48
      #C
      #          x(1) = umean(3)
      #          x(2) = uumean(1,3)
      #          x(3) = uumean(2,3)
      x=[ mw, muw, mvw ]
      #C
      #C Calculate coefficients b0, b1 and b2 in relation W.48
      #C
      #          CALL EC_M_MapVec(SInv,x,b(0))
      #
        #C SYNOPSIS
        #C     CALL EC_M_MapVec(a,x,y)
        #C FUNCTION
        #C     Calculates the image of "x" under the map "a"; y(i) = a(ij)x(j)
      b=sinv.dot(x)
      #C
      #C Find the bias in the vertical velocity via relation W.39
      #C
      #          WBias = b(0)
      wbias=b[0]
    else:
      logging.insane('do NOT compute bias in mean vertical wind')
      #C
      #C Make the sub-matrix of relation W.48 for a plane through origin
      #C
      #          SS2(1,1) = uumean(1,2)
      #          SS2(1,2) = uumean(2,2)
      #          SS2(2,1) = uumean(1,1)
      #          SS2(2,2) = uumean(2,1)
      ss2=pd.DataFrame(data=[ [muv, mvv ],
                              [muu, muv ]])
      #C
      #C Invert this matrix
      #C
      #          CALL EC_M_InvM2(SS2,SS2inv)
#      print ('ss2',ss2)
      ss2inv=pd.DataFrame(np.linalg.pinv(ss2.values), ss2.columns, ss2.index)
#      print ('ss2inv',ss2inv)
      #C
      #C Make RHS of relation W.48 for this submatrix
      #C
      #          x(1) = uumean(2,3)
      #          x(2) = uumean(1,3)
      x=[ mvw, muw ]
#      print ('x',x)
      #C
      #C Calculate coefficients b1 and b2 in relation W.48
      #C
      #          CALL EC_M_Map2Vec(SS2Inv,x,b(1))
      b=[0]+ss2inv.dot(x).tolist()
#      print ('b',b)
      #C
      #C Assume that the calibration of the sonic is ok and has no bias in w
      #C
      #          WBias = 0.D0
      wbias=0.
  else:
    logging.insane('apply Wilczak et al. (2001) code')
    # Wilczak et al. (2001) Appendix A: Matlab example code
    #    flen=length(u);
    #    su=sum(u);
    #    sv=sum(v);
    #    sw=sum(w);
    #    suv=sum(u v );
    #    suw=sum(u w );
    #    svw=sum(v ∗ w 0 );
    #    su2=sum(u ∗ u 0 );
    #    sv2=sum(v ∗ v 0
    flen=len(interval.index)
    su=interval['f_ux'].sum()
    sv=interval['f_uy'].sum()
    sw=interval['f_uz'].sum()
    suv=(interval['f_ux']*interval['f_uy']).sum()
    suw=(interval['f_ux']*interval['f_uz']).sum()
    svw=(interval['f_uy']*interval['f_uz']).sum()
    su2=(interval['f_ux']*interval['f_ux']).sum()
    sv2=(interval['f_uy']*interval['f_uy']).sum()
#    print ('su,sv,sw',su,sv,sw)
#    print ('su2,muv,muw',su2,suv,suw)
#    print ('suv,sv2,svw',suv,sv2,svw)
#    print ('suw,svw,sw2',suw,svw,np.nan)
    #    H=[flen su sv; su su2 suv; sv suv sv2]
    H=np.array([[flen,  su, sv ],
                [  su, su2, suv],
                [  sv, suv, sv2]])
                  
#    print ('H',H)
    #    g=[sw suw svw]
    g=np.array([sw, suw, svw])
#    print ('g',g)
    #    x=H\g
    #b=H.div(g)
    b=np.linalg.solve(H,g)
#    print ('b',b)
    wbias=b[0]
    
  logging.insane('planar fit coefs b1,b2 : '+str(b[0:2]))
  #C
  #C Construct the factors involved in the planar angles
  #C
  #      Sqrt1 = SQRT(b(2)*b(2)+1)
  #      Sqrt2 = SQRT(b(1)*b(1)+b(2)*b(2)+1)
  sqrt1 = np.sqrt(b[2]*b[2]+1.)
  sqrt2 = np.sqrt(b[1]*b[1]+b[2]*b[2]+1.)
  #C
  #C Planar tilt angles alpha and beta in relation W.44
  #C
  #      SinAlpha = -b(1)/Sqrt2
  #      CosAlpha = Sqrt1/Sqrt2
  #      SinBeta = b(2)/Sqrt1
  #      CosBeta = 1.D0/Sqrt1
  sinalpha = -b[1]/sqrt2
  cosalpha = sqrt1/sqrt2
  sinbeta = b[2]/sqrt1
  cosbeta = 1./sqrt1
#  print ('sinalpha',sinalpha)
#  print ('cosalpha',cosalpha)
#  print ('sinbeta',sinbeta)
#  print ('cosbeta',cosbeta)
 
  #
  #      Alpha = 180.D0/Pi*ATAN2(SinAlpha,CosAlpha)
  #      Beta = 180.D0/Pi*ATAN2(SinBeta,CosBeta)
  alpha = np.arctan2(sinalpha,cosalpha)/ec.deg2rad
  beta  = np.arctan2(sinbeta,cosbeta)/ec.deg2rad
#  print alpha,beta
  logging.insane('planar fit angles al,be : {:f},{:f}'.format(alpha,beta))
  #C
  #C Planar (un-)tilt matrix P from relation W.36
  #C
  #      Apf(1,1) = CosAlpha
  #      Apf(1,2) = SinAlpha*SinBeta
  #      Apf(1,3) = -SinAlpha*CosBeta
  #      Apf(2,1) = 0.D0
  #      Apf(2,2) = CosBeta
  #      Apf(2,3) = SinBeta
  #      Apf(3,1) = SinAlpha
  #      Apf(3,2) = -CosAlpha*SinBeta
  #      Apf(3,3) = CosAlpha*CosBeta
  apf=pd.DataFrame.from_records([[cosalpha, sinalpha*sinbeta,-sinalpha*cosbeta],
                    [      0.,          cosbeta,          sinbeta],
                    [sinalpha,-cosalpha*sinbeta, cosalpha*cosbeta]])
#  print ('apf raw:',apf)
  #C
  #C Additional yaw-correction to align the first coordinate axis with
  #C the mean velocity over all runs according to relation W.45
  #C
  #      CALL EC_M_MapVec(Apf,mu,mu)
  (mu,mv,mw)=apf.dot((mu,mv,mw))
  #
  #      UHor = (umean(1)**2+umean(2)**2)**0.5D0
  #      SinGamma = umean(2)/UHor
  #      CosGamma = umean(1)/UHor
  #      Gamma = 180.D0*ACOS(CosGamma)/PI
  #      IF (SinGamma.LT.0.D0) Gamma = 360.D0-Gamma
  #      IF (Gamma.GT.180.D0) Gamma = Gamma-360.D0
  uhor = ec.amount((mu,mv))
#  print ('uhor:',uhor)
  singamma = mv/uhor
#  print ('singamma:',singamma)
  cosgamma = mu/uhor
#  print ('cosgamma:',cosgamma)
  gamma = np.arccos(cosgamma)/ec.deg2rad
#  print ('gamma raw:',gamma)
  if singamma < 0.:
    gamma = 360.-gamma
  if gamma > 180:
    gamma = gamma - 360.
#  print ('gamma raw:',gamma)
  logging.insane('planar fit angles gamma : {:g}'.format(gamma))

  #
  #      Yaw(1,1) = CosGamma
  #      Yaw(1,2) = SinGamma
  #      Yaw(1,3) = 0.D0
  #      Yaw(2,1) = -SinGamma
  #      Yaw(2,2) = CosGamma
  #      Yaw(2,3) = 0.D0
  #      Yaw(3,1) = 0.D0
  #      Yaw(3,2) = 0.D0
  #      Yaw(3,3) = 1.D0
  yaw=pd.DataFrame([[ cosgamma, singamma, 0.],
                    [-singamma, cosgamma, 0.],
                    [       0.,       0., 1.]],
                   index=range(3),columns=range(3))
  #
  #      CALL EC_M_MMul(Yaw,Apf,Apf)
  apf=yaw.dot(apf)                   

  ad= { 'apf_{:0d}{:0d}'.format(i+1,j+1):apf.to_dict('index')[i][j]
        for j in range(3) for i in range(3) }
  an={'alpha':alpha,'beta':beta,'gamma':gamma,'wbias':wbias}
  res=an.copy()
  res.update(ad)  

  logging.insane('planarfit calculation done')
  return res

# ----------------------------------------------------------------
#
#  group averaging intervals into planar fit intervals
#  
def planarfit_times(conf,intervals):
  #
  # get planar fit intervalboundaries
  #
  # processing interval
  date_begin=dateutil.parser.parse(conf['DateBegin']+':00 UTC')
  date_end=dateutil.parser.parse(conf['DateEnd']+':00 UTC')
  #
  # is interval given as a number (assume unit days)
  try:
    v = float(conf['PlfitInterval'])
    u = 'D'
  except ValueError:
    if not isinstance(conf['PlfitInterval'],str):
      logging.critical('PlfitInterval must be numeric or string')
      raise TypeError
    v = float(conf['PlfitInterval'][:-1])
    u = conf['PlfitInterval'][-1:].upper()
  #
  # if value has a fraction (e.g. 0.5D -> 12H)
  if not v.is_integer():
    if u=='W':
      v=round(v/7.)
      u='D'
    elif u=='D':
      v=round(v/24.)
      u='H'
    elif u=='H':
      v=round(v/60.)
      u='H'
    elif u=='M':
      v=round(v/60.)
      u='H'
    elif u=='S':
      v=round(v)
  #
  # if value actually representd a larger unit
  if u=='S' and v % 60 == 0:
    v=v/60.
    u='M'
  if u=='M' and v % 60 == 0:
    v=v/60.
    u='H'
  if u=='H' and v % 24 == 0:
    v=v/24.
    u='D'
  if u=='D' and v % 7 == 0:
    v=v/7.
    u='W'
  #
  freq='{:d}{:s}'.format(int(v),u)
  #
  breaks=pd.date_range(date_begin,date_end,freq=freq)
  #
  # replace last value by end of processing interval
  # https://stackoverflow.com/a/44263575
  breaks=breaks[:-1].union(pd.date_range(date_end,periods=1))
  #
  # make dataframe witch columns for start/end of each 
  # planar fit interval
  pint=pd.DataFrame(data={'begin':breaks[:-1], 
                            'end':breaks[1:]})   
                            
  logging.insane('planar fit interval boundaries:')
  for i in pint.to_dict('records'):
    logging.insane('{:s} -- {:s}'.format(
      i['begin'].strftime('%Y-%m-%d %H:%M'),
      i['end'].strftime('%Y-%m-%d %H:%M')))
  return pint

# ----------------------------------------------------------------
#
#  write planar fit file
#  
def planarfit_to_file(conf,intervals):
  #
  # get file name from config
  #
  plfitpath=ecconfig.get(conf,'Parmdir')
  plfitbase=ecconfig.get(conf,'PlfName')
  plfitname=os.path.join(plfitpath,plfitbase)
  #
  # open file
  logging.debug('writing planarfit output to: {:s}'.format(plfitname))
  plfitfile=io.open(plfitname, 'w+')
  #
  # 
  fmt= '{:8d} '*6+' '+'{:20.10f} '*13
  bla=['apf_{:0d}{:0d}'.format(i+1,j+1) for j in range(3) for i in range(3)]
  for i in intervals.to_dict(orient='rows'):
    line=fmt.format( 
         i['begin'].dayofyear+i['begin'].year*1000,i['begin'].hour,i['begin'].minute,
         i['end'].dayofyear+i['end'].year*1000,i['end'].hour,i['end'].minute,
         i['alpha'],i['beta'],i['gamma'],i['wbias'],
         *[i[x] for x in bla]
         ).replace('nan','NaN')
#           Write(PlfFile,100) (StartTime(i),i=1,3),
#     &           (StopTime(i),i=1,3), Alpha, Beta, Gamma, WBias,
#     &           ((Apf(i,j),i=1,3),j=1,3)
# 100       FORMAT(6(I8,1X),1X,13(F20.10,1X))
    plfitfile.write(unicode(line))
    
  plfitfile.close()

# ----------------------------------------------------------------
#
#  perform planar fit for the whole period
#  
def planarfit(conf,intervals):
  logging.insane('starting planarfit')
  #
  # get planarfit intervals
  pint=planarfit_times(conf,intervals)
  #
  # apply planarfit intervals as grouping to averaging intervals 
  #
  # add column
  intervals['plfitint']=np.nan
  pint['plfitint']=pint.index.values
  # evaluate times
  for ii,i in intervals.iterrows():
    for pi,p in pint.iterrows():
      if ( i['begin'] < p['end'] and i['end'] >= p['begin']  ):
        intervals.loc[ii,'plfitint']=pi
    
  logging.insane('planar fit intervals:')
  for i in pint.to_dict('records'):
    logging.insane('{:s} - {:s}: {:d}'.format(
      i['begin'].strftime('%Y-%m-%d %H:%M'),
      i['end'].strftime('%Y-%m-%d %H:%M'),
      i['plfitint']))
  # 
  # calculate planar fit for each planarfit interval
  plcalc=intervals.groupby(['plfitint']).apply( 
            lambda x: planarfit_interval(False,False,x) )
  # covert multi-index single column to multiple columns  
  planang=pd.DataFrame.from_records(plcalc.values)
  
  # be verbose
  logging.info('fitted angles: (alpha,beta,gamma,wbias)')
  for p in planang.to_dict('records'):
    logging.info('               ({:.3f}, {:.3f}, {:.3f}, {:.3f})'.format(
                               p['alpha'],p['beta'],p['gamma'],p['wbias']))
  #
  # distribute planar fit results back to each averaging interval
  #                               
  intervals=intervals.join(planang, on='plfitint', rsuffix='_plfit')
  #
  # write output
  #
  planang=pd.merge(pint,planang,left_index=True,right_index=True)
  pof=ecconfig.get(conf,'PreOutFormat')
  if pof=='NetCDF' or pof=='TOA5':
#           Write(PlfFile,100) (StartTime(i),i=1,3),
#     &           (StopTime(i),i=1,3), Alpha, Beta, Gamma, WBias,
#     &           ((Apf(i,j),i=1,3),j=1,3)
# 100       FORMAT(6(I8,1X),1X,13(F20.10,1X))
    planarfit_to_file(conf,planang)
  
  logging.insane('finished planarfit')
  return intervals

## ----------------------------------------------------------------
#
#  main routine
#  
def preprocessor(conf):

  #
  # auto-select number of threads
  #conf['nproc']=0
  # select sequential execution
  #conf['nproc']=1
  
  conf=check_raw_columns(conf)  
  
#  ecdb.dbfile=os.path.join(ecconfig.get(conf,'DatDir'),'database.sqlite')
  
  read_raw_data(conf)
  
  db = ecconfig.get(conf,'DateBegin')
  de = ecconfig.get(conf,'DateEnd')
  if db=='' or de=='':
    time_range=ecfile.get_time_range(ecconfig.get(conf,'RawDir'),ecconfig.get(conf,'RawFastData'))
    if db == '' :
      conf['DateBegin']=time_range[0].strftime('%Y-%m-%d %H:%M')
    if de == '' :
      conf['DateEnd']=time_range[1].strftime('%Y-%m-%d %H:%M')
    logging.info('auto-detected time range  "{:s}" - "{:s}"'.format(ecconfig.get(conf,'DateBegin'),ecconfig.get(conf,'DateEnd')))
  else:
    logging.info('requested data time range "{:s}" - "{:s}"'.format(ecconfig.get(conf,'DateBegin'),ecconfig.get(conf,'DateEnd')))

  intervals=init_intervals(conf)      

  intervals=process_slow(conf,intervals)
  
  intervals=process_fast(conf,intervals)

  dopf = ecconfig.get(conf,'DateBegin')
  logging.insane('dopf: '+str(dopf))
  if not (dopf=='F' or dopf == False):
    intervals=planarfit(conf,intervals)

  pof=ecconfig.get(conf,'PreOutFormat')
  logging.insane('pof: '+str(pof))
  if pof=='NetCDF' or pof=='TOA5':
    intervals_to_file(conf,intervals)
    flags1_to_file(conf, intervals)
  
  return intervals  

  
 

#----------------------------------------------------------------
#
# user interface
#
def main():

  stages=['start','pre', 'plan', 'flux','post','out']
  
  parser = argparse.ArgumentParser(
    description='EC-PeT Preprocessor')
  parser.add_argument('-p','--processes',dest='nproc', metavar='NUM',
                     nargs='?',default=0,
                     help='number of parallel processes to run [0=auto]')
  parser.add_argument('-s','--stage',dest='stage', metavar='STAGE',
                     choices=stages,nargs='?',default='start',
                     help='(re)start at processing stagerun %(default)')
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
  logging.normal('EC-PeT Data Processor')
  logging.normal('(c) 2018- Clemens Druee, Umweltmeteorologie, Uni Trier')
  logging.normal('')
  logging.normal('logging level: {:s}'.format(logging.getLevelName(logging.root.getEffectiveLevel())))
  #
  # get numeric value of stage to start at
  startat=stages.index(args.stage)
  #
  conf_current=ecconfig.read_file(args.conf)
  conf_default=ecconfig.read_file(ecconfig.default())
  conf = ecconfig.complete(conf_default,conf_current)
  #
  logging.normal('performing basic check of configuration')
  ecconfig.check_basic(conf)
  #
  ecdb.dbfile=os.path.join(ecconfig.get(conf,'DatDir'),'database.sqlite')
  logging.normal('using database file: {:s}'.format(ecdb.dbfile))
  #
  # run main routine
  conf['nproc']=int(float(args.nproc))
  logging.info('using {:d} parallel processes'.format(conf['nproc']))
  #
    #
  if startat <= 1:
    logging.info('calling preprocessor')
    intervals=preprocessor(conf)
    logging.info('finished preprocessor')
    ecdb.ingest_df(intervals,station_name='pre',table_name='intervals',time_column='begin')
  if startat <= 2:
    try:
      intervals
    except NameError:
      intervals=ecdb.retrieve_df(station_name='pre',table_name='intervals')
    logging.info('calling planar fit')
    intervals=planarfit(conf,intervals)
    logging.info('finished planar fit')
    ecdb.ingest_df(intervals,station_name='plan',table_name='intervals',time_column='begin')
  if startat <= 3:
    try:
      intervals
    except NameError:
      intervals=ecdb.retrieve_df(station_name='plan',table_name='intervals')
    logging.info('calling flux calclation')
    intervals=ecncdf.process_flux(conf,intervals)
    logging.info('finished flux calclation')
    ecdb.ingest_df(intervals,station_name='flux',table_name='intervals',time_column='begin')
#  if startat <= 4:
#    try:
#      intervals
#    except NameError:
#      intervals=ecdb.retrieve_df(station_name='flux',table_name='intervals')
#    logging.info('calling postprocessor')
#    intervals=ecncdf.postprocessor(conf,intervals)
#    logging.info('finished postprocessor')
  
 
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
  #
  #
  main()
