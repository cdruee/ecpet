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
import ConfigParser

logging.basicConfig(level=logging.DEBUG)

#default values
defaults={
  'ParmDir':'',
  'ConfName':'ec-frame.conf',
  'ExeDir':'',
  'ec_pre':'ec_pre',
  'ec_fit':'planang',
  'ec_calc':'ec_ncdf',
  'ec_post':'ec_post',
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

#    logging.getLevelName(logging.getLogger().getEffectiveLevel())

  logging.debug('working directory: %s'%os.getcwd())
  logging.debug('run_action selected: "%s"'%arglist['run_action'])  
  #
  # split arlist into inetrnal variables and options
  #
  action=arglist['run_action']
  opt={}
  for k,v in arglist.items():
    if k[0:4] != 'run_': opt[k]=v

  ConfName=opt['ConfName']
#  AvgInterval=opt['AvgInterval']
#  DateBegin=opt['DateBegin']
#  DateEnd=opt['DateEnd']
  RawDir =opt['RawDir']
  RawFastName=opt['RawFastName']
  RawSlowName=opt['RawSlowName']
#  OutDir=opt['OutDir']
#  PlfitInterval=opt['PlfitInterval']

  conf = ConfigParser.SafeConfigParser()
  # preserve case 
  # http://stackoverflow.com/questions/1611799/
  #        preserve-case-in-configparser/1611877
  conf.optionxform=str
  
  if action in ['run','update']:   
    logging.info('reading configuration fomr %s'%ConfName)
    conf.read(ConfName)
  elif action in ['make']:
    pass
#    conf_fill(conf)
  else:
    logging.critical('internal error: unkown action "%s"'%action)
    raise ValueError
    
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
  # create fast-data file list (expand patterns)
  #
  list_fast=find_files(RawDir,RawFastName)
  # quit if nothing id found
  if len(list_fast) == 0 :
    logging.critical('no fast-data files found')
    quit()
  else:
    logging.info('found %i fast-data files'%len(list_fast))
  opt['RawFastData']=' '.join(list_fast)
  logging.debug('RawFastData="%s"'%opt['RawFastData'])
    
  #  
  # create slow-data file list (expand patterns)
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
  opt['RawSlowData']=' '.join(list_slow)
  logging.debug('RawSlowData="%s"'%opt['RawSlowData'])  

    
  if action == 'update':
    for k,v in opt.items():
      if v is not None:
        print k,v
        conf.set('Main',k,v)
  
  conf.write(open('test.conf','w'))
          
    


# ec_progs=defaults(['ec_pre','ec_fit','ec_calc','ec_post'])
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
  subparsers = parser.add_subparsers(dest='run_action')
  parser_r = subparsers.add_parser('run',
                      help='use existing configuration file (as it is)')
  parser_u = subparsers.add_parser('update',
                      help='use existing configuration file '+
                       'but update it according to the '+
                       'command-line options')
  parser_m = subparsers.add_parser('make',
                      help='generate a new default configuration file '+
                      '(including the command-line options)')
                      
  for i in [parser_r,parser_u,parser_m]:
    i.add_argument('-c', '--ConfName', 
                        dest='ConfName', nargs=1,
                        help='name of the configuration file '+
                        '[%s]'%defaults['ConfName'],
                        metavar='FILE')
                      
  for i in [parser_u,parser_m]:
    i.add_argument('-a', '--AvgInterval', 
                        dest='avgstring', nargs='?',
                        help='duration for the averaging interval in seconds'+
                        '[%s]'%defaults['AvgInterval'],
                        metavar='SECONDS')
    i.add_argument('-b', '--DateBegin', 
                        dest='DateBegin', nargs='?',
                        help='start time of fist averaging interval',
                        metavar='TIMESTAMNP')
    i.add_argument('-e', '--DateEnd', 
                        dest='DateEnd', nargs='?',
                        help='end time of fist averaging interval',
                        metavar='TIMESTAMNP')
    i.add_argument('-d', '--RawDir',
                        dest='RawDir', nargs='?',
                        help='directory containing the data to process. '+
                        'all names specified under -f or -s are relative '+
                        'to this directory '+
                        '[%s]'%defaults['RawDir'],
                        metavar='DIR')
    i.add_argument('-f', '--RawFastName', dest='RawFastName', nargs='+',
                        help='fast (high frequency) data files: given as'+
                        'one or more filenames, wildcard pattern, or '+
                        'a sub-directory of RawDir (for all files within)'+
                        '[%s]'%defaults['RawFastName'],
                        metavar='FILE')
    i.add_argument('-s', '--RawSlowName', dest='RawSlowName', nargs="+",
                        help='fast (high frequency) data files: given as'+
                        'one or more filenames, wildcard pattern, or '+
                        'a sub-directory of RawDir (for all files within)'+
                        '[%s]'%defaults['RawSlowName'],
                        metavar='FILE')
    i.add_argument('-o', '--OutDir', dest='OutDir', nargs='?',
                        help='directory where to store the output '+
                        '[%s]'%defaults['OutDir'],
                        metavar='FILE')
    i.add_argument('-p', '--PlfitInterval', 
                        dest='plfitstring', nargs='?',
                        help='duration for the averaging interval in days'+
                        '[%s]'%defaults['PlfitInterval'],
                        metavar='DAYS')

  verb=parser.add_mutually_exclusive_group()
  verb.add_argument('-v', '--verbose', dest='run_verb', action='store_const',
                      const=logging.INFO, help='enable verbose output')
  verb.add_argument('-D', '--debug', dest='run_verb', action='store_const',
                      const=logging.DEBUG, help='enable debugging output')

  arglist = vars(parser.parse_args())

  print arglist 
  
  # convert lenght-1 lists into strings
  for a in arglist:
    if isinstance(arglist[a],list):
      if len(arglist[a])==1: arglist[a]=arglist[a][0]

  #set logging level
  if arglist['run_verb'] != None:
    logging.basicConfig(level=arglist['run_verb'])
    if arglist['run_verb']==logging.DEBUG :
      verb=6
    else:
      verb=5
  else:
    logging.basicConfig(level=logging.WARNING)
    verb=4
  logging.debug('ec-logging level: %i'%verb)
  del(arglist['run_verb'])

  # convert averaging string into seconds
  if arglist['avgstring'] is not None:
    logging.debug('got averaging string "%s"'%arglist['avgstring'])
    arglist['AvgInterval']=string_to_interval(arglist['avgstring'])
    logging.debug('converted to AvgInterval=%is'%arglist['AvgInterval'])
  else:
    arglist['AvgInterval']=None    
  del(arglist['avgstring'])

  # convert planarfit interval string into seconds
  if arglist['plfitstring'] is not None:
    logging.debug('got planar-fit interval string "%s"'%arglist['plfitstring'])
    arglist['PlfitInterval']=string_to_interval(arglist['plfitstring'])
    logging.debug('converted to PlfitInterval=%is'%arglist['PlfitInterval'])
  else:
    arglist['PlfitInterval']=None    
  del(arglist['plfitstring'])

  # fill in defaults for options not specified  
  for i in ['AvgInterval','ConfName','RawDir','RawFastName','RawSlowName',
            'OutDir','PlfitInterval']:
    if arglist[i] is None:
      arglist[i]=defaults[i]

  for k,v in arglist.items():
    logging.debug('arglist: %s = %s'%(k,v))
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
