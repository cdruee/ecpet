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
import io,sys
import os,glob
import logging

logging.basicConfig(level=logging.DEBUG)

#default values
defaults={
  'ParmDir':'',
  'ConfName':'ec-frame.conf',
  'ExeDir':'',
  'ec_pre':'ec_pre',
  'ec_fit':'planang',
  'ec_calc':'ec_ncdf',
  'ec_post':'ex_post',
  'RawDir':'',
  'RawFastName':'*ts*',
  'RawSlowName':'*rpv*',
  'DatDir':'',
  'OutDir':'',
  'AvgInterval':'1800',
  'PlfitInterval':'7d'
}

# ################################################################
#
# utitlity functions
#
# ----------------------------------------------------------------
#
# check if a file is in TOA5-format
#
def toa5_check_file(filename):
  try:
    with io.open(filename, 'r', encoding='latin1') as fid:
      # read header line 1
      magic=fid.read()[1:5]
  except IOError:
    logging.warning('Error reading file: '+filename)
    result=False
  else:
    if magic != 'TOA5':
      logging.debug('expected "TOA5", got %s'%unicode(magic))
      logging.warning('not a TOA5 file: '+filename)
      result=False
    else:
      result=True
  return result


# ----------------------------------------------------------------
#
# convert string to time interval
#
def string_to_interval(string):
  suffix=''
  try:
    interval=int(string)
  except:
    if len(string) <= 1:
      raise ValueError('missing number in time interval string: %s'%string)
    else:
      suffix=string[-1]
      string=string[:-1]
  try:
    interval=float(string)
  except:
      raise ValueError('incomprehensible time interval string: %s'%string)
  if suffix=='':
    #seconds
    factor=1
  elif suffix=='m':
    #minutes
    factor=60
  elif suffix=='h':
    #hours
    factor=3600
  elif suffix=='d':
    #days
    factor=86400
  elif suffix=='w':
    #weeks
    factor=7*86400
  else: 
    ValueError('unkown time unit in time interval string: %s'%string)
  return factor*interval


# ----------------------------------------------------------------
#
# find files from pattern list
#
def find_files(path,names):
  # make names a non-empty list 
  if names is None: 
    names=['']
  elif isinstance(names,str):
    names=[names]
  elif len(names) == 0: 
    names=['']
  # now iterate names  
  file_list=[]
  for name in names:
    pattern=os.path.join(path,name)
    logging.debug('searching for "%s"'%pattern)
    # if RawDir filename exists   
    if os.path.exists(pattern):
      # if it is a file -> use only this one
      if os.path.isfile(pattern):
        file_list=file_list+[pattern]
        logging.debug('found data file %s'%pattern)
      # if it is a dir -> use all files in this dir (but no recursion) 
      elif os.path.isdir(pattern):
        new_list=os.listdir(pattern)
        logging.debug('found %i data files in %s'%(len(new_list),pattern))
        for file in new_list:
          file_list.append(os.path.join(pattern,file))
    # if RawDir filename does not exist, assume its a glob pattern
    else:       
      new_list=[]
      for file in glob.glob(pattern):
        if os.path.isfile(file):
          new_list.append(file)
      logging.debug('found %i data files matching %s'%(len(new_list),pattern))
      file_list=file_list+new_list
  logging.debug('found %i files in total'%len(file_list))
  # check if files are in TOA5-format:
  toa5_list = [x for x in file_list if toa5_check_file(x)]
  logging.debug('found %i files in TOA5 format'%len(toa5_list))
  return toa5_list


# ################################################################
#
# main processing
#
def main(arglist):

  logging.debug('working directory: %s'%os.getcwd())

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

  print arglist['ConfName']
  print arglist['action']



  avgstring=arglist['AvgInterval']
  DateBegin=arglist['DateBegin']
  DateEnd=arglist['DateEnd']
  RawDir =arglist['RawDir']
  RawFastName=arglist['RawFastName']
  RawSlowName=arglist['RawSlowName']
  OutDir=arglist['OutDir']
  plfitstring=arglist['PlfitInterval']
  
  #
  # convert averaging string into seconds
  #
  logging.debug('got averaging string "%s"'%avgstring)
  AvgInterval=string_to_interval(avgstring)
  logging.debug('converted to AvgInterval=%is'%AvgInterval)

  #
  # convert planarfit interval string into seconds
  #
  logging.debug('got planar-fit interval string "%s"'%plfitstring)
  PlfitInterval=string_to_interval(plfitstring)
  logging.debug('converted to PlfitInterval=%is'%PlfitInterval)
    
  #
  # test if RawDir exists  
  #
  logging.debug('got RawDir string "%s"'%RawDir)
  if RawDir == '': 
    RawDir='.'
  if not os.path.isdir(RawDir):
    logging.critical('data directory not found: %s'%RawDir)
    quit()
  else:
    logging.info('data directory found: %s'%RawDir)
  #
  # find fast data files
  #
  list_fast=find_files(RawDir,RawFastName)
  # quit if nothing id found
  if len(list_fast) == 0 :
    logging.critical('no fast-data files found')
    quit()
  else:
    logging.info('found %i fast-data files'%len(list_fast))
  RawFastData=" ".join(list_fast)
  logging.debug('RawFastData="%s"'%RawFastData)
    
  #  
  # find slow data files
  #  
  if RawSlowName==['']:
    list_slow=list_fast
    logging.info('using fast-data files as slow-data files)')
  else:
    list_slow=find_files(RawDir,RawSlowName)
  # quit if nothing is found
  if len(list_slow) == 0 :
    logging.critical('no slow-data files found')
    quit()
  else:
    logging.info('found %i slow data files'%len(list_slow))
  RawSlowData=" ".join(list_slow)
  logging.debug('RawSlowData="%s"'%RawSlowData)  
    
    
#  for ec in ec_progs:  
#    f_conf=open(conffile,'r')
#    proc = subprocess.Popen([ec], 
#                            stdin=f_conf,
#                            stdout=subprocess.PIPE,
#                            stderr=subprocess.STDOUT,
#                            shell=False)
#    (out, err) = proc.communicate()
#    f_conf.close()


# ----------------------------------------------------------------
#
# command line interface
#
def command_line_parser(default):
  #read command line
  parser = argparse.ArgumentParser(description='Run eddy-covariance'+
                       ' processing by ECPACK/EC-FRAME')
  swconf=parser.add_mutually_exclusive_group()
  swconf.add_argument('-C', '--update-conf', 
                      dest='updateconf', nargs=1,
                      help='use this configuration file '+
                      '(but update it according to the given parameters)'+
                      '[%s]'%defaults['ConfName'],
                      metavar='CONF')
#                      , 
#                      default=defaults['ConfName'])
  swconf.add_argument('-c', '--conf', 
                      dest='conf', nargs=1,
                      help='use this configuration file (as it is)'+
                      '[%s]'%defaults['ConfName'],
                      metavar='CONF')
#                      , 
#                      default=defaults['ConfName'])
  swconf.add_argument('-N', '--make-conf', 
                      dest='makeconf', nargs=1,
                      help='generate a new default configuration file  '+
                      '(but update it according to the given parameters)'+
                      '[%s]'%defaults['ConfName'],
                      metavar='CONF')
#                      , 
#                      default=defaults['ConfName'])
  parser.add_argument('-a', '--AvgInterval', 
                      dest='AvgInterval', nargs='?',
                      help='duration for the averaging interval in seconds'+
                      '[%s]'%defaults['AvgInterval'],
                      metavar='SECONDS')
#                      , 
#                      default=defaults['AvgInterval'])
  parser.add_argument('-b', '--DateBegin', 
                      dest='DateBegin', nargs='?',
                      help='start time of fist averaging interval',
                      metavar='TIMESTAMNP')
#                      , 
#                      default=None)
  parser.add_argument('-e', '--DateEnd', 
                      dest='DateEnd', nargs='?',
                      help='end time of fist averaging interval',
                      metavar='TIMESTAMNP')
#                      , 
#                      default=None)
  parser.add_argument('-d', '--RawDir',
                      dest='RawDir', nargs='?',
                      help='directory containing the data to process. '+
                      'all names specified under -f or -s are relative '+
                      'to this directory '+
                      '[%s]'%defaults['RawDir'],
                      metavar='DIR')
#                      ,
#                      default=defaults['RawDir'])
  parser.add_argument('-f', '--RawFastName', dest='RawFastName', nargs='+',
                      help='fast (high frequency) data files: given as'+
                      'one or more filenames, wildcard pattern, or '+
                      'a sub-directory of RawDir (for all files within)'+
                      '[%s]'%defaults['RawFastName'],
                      metavar='FILE')
#                      ,
#                      default=defaults['RawFastName'])
  parser.add_argument('-s', '--RawSlowName', dest='RawSlowName', nargs="+",
                      help='fast (high frequency) data files: given as'+
                      'one or more filenames, wildcard pattern, or '+
                      'a sub-directory of RawDir (for all files within)'+
                      '[%s]'%defaults['RawSlowName'],
                      metavar='FILE')
#                      ,
#                      default=defaults['RawSlowName'])
  parser.add_argument('-o', '--OutDir', dest='OutDir', nargs='?',
                      help='directory where to store the output '+
                      '[%s]'%defaults['OutDir'],
                      metavar='FILE')
#                      ,
#                      default=defaults['OutDir'])
  parser.add_argument('-p', '--PlfitInterval', 
                      dest='PlfitInterval', nargs='?',
                      help='duration for the averaging interval in days'+
                      '[%s]'%defaults['PlfitInterval'],
                      metavar='DAYS')
#                      , 
#                      default=defaults['PlfitInterval'])
  verb=parser.add_mutually_exclusive_group()
  verb.add_argument('-v', '--verbose', dest='verb', action='store_const',
                      const=logging.INFO, help='enable verbose output')
  verb.add_argument('-D', '--debug', dest='verb', action='store_const',
                      const=logging.DEBUG, help='enable debugging output')

  arglist = vars(parser.parse_args())
  
  # -c/--conf mut be the only argument
  if arglist['conf'] is not None:
    for k,v in  arglist.items():
      print k,v
      if k not in ['conf','verb'] and v is not None:
        logging.critical('option -c mut not occur together with any other option')
        quit()
    arglist['ConfName']=arglist['conf']
    arglist['action']='freeze'
  else:
    if arglist['updateconf'] is not None:
      arglist['ConfName']=arglist['updateconf']
      arglist['action']='update'
    elif arglist['makeconf'] is not None:
      arglist['ConfName']=arglist['makeconf']
      arglist['action']='make'
    else:
      arglist['ConfName']=default['ConfName']
      arglist['action']='auto'
  for i in ['conf','makeconf','updateconf']:
    del arglist[i]
    
  # fill in defaults for options not specified  
  for i in ['AvgInterval','ConfName','RawDir','RawFastName','RawSlowName',
            'OutDir','PlfitInterval']:
    if arglist[i] is None:
      arglist[i]=defaults[i]

  return arglist
   
# ----------------------------------------------------------------
#
# graphical interface  using wxpython 
#
def graphical_interface(defaults):
  logging.debug('GUI stub called')
  quit()
#  app = wx.App(False)  # Create a new app, don't redirect stdout/stderr to a window.
#   5 frame = wx.Frame(None, wx.ID_ANY, "Hello World") # A Frame is a top-level window.
#   6 frame.Show(True)     # Show the frame.
#   7 app.MainLoop()

    
    
# ----------------------------------------------------------------
#
# switch user interface
#
def user_interface():
  # check number of command line arguments
  # 1 -> only command given
  if len(sys.argv) > 1 :
    # if command line arguments are present
    arglist = command_line_parser(defaults)
  else:
    # if called without any argument call GUI
    try:
      arglist=graphical_interface(defaults)
    except:
      quit()
  # call main processing
  main(arglist)

    
# ----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
    user_interface()
