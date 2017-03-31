#!/usr/bin/python
# -*- coding: utf-8 -*-

# ##############################################################
#  program ec-frame-run
#
#  a wrapper to run eddy-covariance processing by ec-pach/ec-frame
#
#  (C) 2017 Clemens Druee, Umweltmeteorologie, Universitaet Trier
#
# ##############################################################


import argparse
import io
import os,glob
import logging
import subprocess

def getfields(line):
  #
  #  split line read from file into fields
  #
  line=line.replace('\n', '')
  fields=line.split(',')
  for i in range(0, len(fields)):
      fields[i]=fields[i].replace('"', '')
  return fields

def toa5_check_file(filename):
  with io.open(filename, 'r', encoding='latin1') as fid:
    # read header line 1
    fields=getfields(fid.readline())
  if fields[0] != 'TOA5':
    logging.debug('expected "TOA5", got %s'%fields[0])
    logging.warning('not a TOA5 file: '+filename)
    result=False
  else:
    result=True
  return result

def toa5_get_header(filename):
  header={}
  with io.open(filename, 'r') as fid:
    # read header line 1
    fields=getfields(fid.readline())
    header['station_name']=fields[1] 
    header['logger_name']=fields[2]
    header['logger_serial']=fields[3]
    header['logger_os']=fields[4]
    header['logger_prog']=fields[5]
    header['logger_sig']=fields[6]
    header['table_name']=fields[7]
    # read header line 2
    columns=getfields(fid.readline())
    columnnames=[]
    for col in columns:
        columnnames.append(re.sub('[\(\)]','_',col))
    header['column_count']=len(columnnames)    
    header['column_names']=columnnames    
    # read header line 3
    header['column_units']=getfields(fid.readline())
    # read header line 4
    header['column_sampling']=getfields(fid.readline())
  return header

# main program #########################################################
if __name__ == '__main__':
  #defaults
  conffile='ec-frame.conf'
  ec_progs=('ec_pre','planang','ec_ncdf','ec_post')
  #read command line
  parser = argparse.ArgumentParser(description='Run eddy-covariance'+
                       ' processing by ECPACK/EC-FRAME')
  parser.add_argument('-a', '--averaging', dest='averaging', nargs='+',
                      help='duration for the averaging interval in seconds',
                      metavar='TIMESTAMNP', default='1800')
  parser.add_argument('-b', '--begin', dest='begin', nargs='+',
                      help='start time of fist averaging interval',
                      metavar='TIMESTAMNP', default=None)
  parser.add_argument('-e', '--end', dest='end', nargs='+',
                      help='end time of fist averaging interval',
                      metavar='TIMESTAMNP', default=None)
  parser.add_argument('-d', '--datadir', dest='datadir', nargs='+',
                      help='directory containing the data to process. '+
                      'all names specified under -f or -s are relative '+
                      'to this directory',
                      metavar='DIR', default='.')
  parser.add_argument('-f', '--fast', dest='fast', nargs='+',
                      help='fast (high frequency) data files: given as'+
                      'one or more filenames, wildcard pattern, or '+
                      'a sub-directory of datadir (for all files within)',
                      metavar='FILE', default='*.dat')
  parser.add_argument('-s', '--slow', dest='slow', nargs="+",
                      help='fast (high frequency) data files: given as'+
                      'one or more filenames, wildcard pattern, or '+
                      'a sub-directory of datadir (for all files within)',
                      metavar='FILE', default=None)
  parser.add_argument('-o', '--outdir', dest='outdir', nargs='+',
                      help='directory where to store the output',
                      metavar='DIR', default='.')
  verb=parser.add_mutually_exclusive_group()
  verb.add_argument('-v', '--verbose', dest='verb', action='store_const',
                      const=logging.INFO, help='enable debugging output')
  verb.add_argument('-D', '--debug', dest='verb', action='store_const',
                      const=logging.DEBUG, help='enable debugging output')
  arglist = vars(parser.parse_args())
  
  if arglist['verb'] != None:
    logging.basicConfig(level=arglist['verb'])
    if arglist['verb']==logging.DEBUG :
      verb=6
    else:
      verb=5
  else:
    logging.basicConfig(level=logging.WARNING)
    verb=4
  logging.debug('ec-logging level: %i'%verb)
#    logging.getLevelName(logging.getLogger().getEffectiveLevel())
   
  averaging=arglist['averaging']
  time_begin=arglist['begin']
  time_end=arglist['end']
  datadir=arglist['datadir']
  files_fast=arglist['fast']
  files_slow=arglist['slow']
  outdir=arglist['outdir']

  # convert averaging into seconds
  suffix=''
  try:
    interval=int(averaging)
  except:
    if len(averaging) <= 1:
      raise ValueError('missing number in averaging value: %s'%averaging)
    else:
      suffix=averaging[-1]
      averaging=int(averaging)
  try:
    interval=int(averaging)
  except:
      raise ValueError('ncomprehensible averaging value: %s'%averaging)
  if suffix=='':
    #seconds
    factor=1
  elif suffix=='m':
    #minutes
    factor=60
  elif suffix=='h':
    #hours
    factor=3600
  else: 
    ValueError('unkown time unit ins averaging value: %s'%averaging)
  interval=factor*interval  
    
  #
  # find fast data files
  #
  # test if datadir exists  
  if not os.path.isdir(datadir):
    logging.critical('data directory not found: %s'%datadir)
    quit()
  # empty list  
  list_fast=[]
  # if datadir filename exists   
  if os.path.exists(os.path.join(datadir,files_fast)):
    # if it is a file -> use only this one
    if os.path.isfile(os.path.join(datadir,files_fast)):
      list_fast=[os.path.join(datadir,files_fast)]
      logging.debug('found fast-data file %s'%list_fast[1])
    # if it is a dir -> use all files in this dir (but no recursion) 
    elif os.path.isdir(os.path.join(datadir,files_fast)):
      for root, dirs, files in os.listdir(datadir):
        for file in files:
          list_fast.append(os.path.join(datadir,file))
      logging.debug('found %i fast-data files in %s'%(len(list_fast),files_fast))
  # if datadir filename does not exist, assume its a glob pattern
  else:       
    for file in glob.glob(os.path.join(datadir,files_fast)):
      list_fast.append(os.path.join(datadir,file))
    logging.debug('found %i fast-data files matching %s'%(len(list_fast),files_fast))
  # quit if nothing is found
  if len(list_fast) == 0 :
    logging.critical('no fast data files found')
    quit()
    
    
  # find slow data files
  if files_slow==None:
    list_slow=list_fast
    logging.debug('found fast-data file %s'%list_fast[1])
  else:
    list_slow=[]
    if os.path.exists(os.path.join(datadir,files_slow)):
      if os.path.isfile(os.path.join(datadir,files_slow)):
        list_slow=[os.path.join(datadir,files_slow)]
      elif os.path.isdir(os.path.join(datadir,files_slow)):
        for root, dirs, files in os.listdir(datadir):
          for file in files:
            list_slow.append(os.path.join(datadir,file))
    else:       
      for file in glob.glob(os.path.join(datadir,files_slow)):
        list_slow.append(os.path.join(datadir,file))
    
    
    
#  for ec in ec_progs:  
#    f_conf=open(conffile,'r')
#    proc = subprocess.Popen([ec], 
#                            stdin=f_conf,
#                            stdout=subprocess.PIPE,
#                            stderr=subprocess.STDOUT,
#                            shell=False)
#    (out, err) = proc.communicate()
#    f_conf.close()
  