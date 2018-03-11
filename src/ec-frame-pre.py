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
    if colnam[i] is not None:
      logging.debug('we got a refrence column "%s"'%refnam[i])
      print refnam[i],colnam[i]
      intervals[refnam[i]]=do[colnam[i]].values

  return intervals    
     
# ----------------------------------------------------------------
#
#  expand start date definitions to interval times
#  return dataframe
#  
def process_interval(p):
  pass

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
  conf['nproc']=0
  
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
  
  nproc=conf['nproc']
  logging.info('starting {:d} parallel processes'.format(nproc))
  if nproc==0:
    pool = Pool()
  else:
    pool = Pool(nproc)
  args=[tuple(x) for x in intervals.to_records(index=False)]
  pool.map(process_interval,args)
    
 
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
