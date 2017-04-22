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

cwd= os.getcwd()
all_options=['AvgInterval','ConfName','DateBegin','DateEnd',
            'RawDir','RawFastData','RawSlowData',
            'OutDir','PlfitInterval']
 
# ################################################################
#
# utitlity functions
#
# ----------------------------------------------------------------
#
# remove quotes around a string
#
def unquote(string):
  if string.startswith('"') and string.endswith('"'):
    string = string[1:-1]
  elif string.startswith('\'') and string.endswith('\''):
    string = string[1:-1]
  return string  
# ----------------------------------------------------------------
#
# remove quotes around a string
#
def uncomment(string):
  for sep in ['#','//']:
    if sep in string:
      string=string.split(sep, 1)[0]
  return string  
# ----------------------------------------------------------------
#
# get subset of a dict
# (https://www.safaribooksonline.com/library/view/python-cookbook-2nd/0596007973/ch04s14.html)
#
def sub_dict(somedict, somekeys, default=None):
  return dict([ (k, somedict.get(k, default)) for k in somekeys ])
# ----------------------------------------------------------------
#
# read config file that contains no sections
# (http://stackoverflow.com/questions/2819696/parsing-properties-file-in-python/28563058#28563058)
#
def read_conf_file(f):
  logging.debug('parsing config file %s'%f)
  with open(f) as fid:
    content=fid.readlines()
  cd={} 
  for line in content:
    l = uncomment(line.strip())
    if '=' in l:
      k,v=l.split('=',2)
      cd[k.strip()]=v.strip()

#    config = StringIO.StringIO()
#    config.write('[dummy_section]\n')
#    config.write(fid.read().replace('%', '%%'))
#    config.seek(0, os.SEEK_SET)
#
#    cp = ConfigParser.SafeConfigParser()
#    # preserve case 
#    # http://stackoverflow.com/questions/1611799/
#    #    preserve-case-in-configparser/1611877
#    cp.optionxform=str
#    cp.readfp(config)
#    cd=dict(cp.items('dummy_section'))

  for i in cd:
   cd[i]=unquote(cd[i])
     
  return cd

# ----------------------------------------------------------------
#
# write config file that contains no sections
#
def write_conf_file(f,cd):
  logging.debug('writing config file %s'%f)
  
  # put quotes around non-numeric values
  for i in cd:
    try:
      float(cd[i])
    except ValueError:
      cd[i]='"'+cd[i]+'"'
 # write all values
  with open(f,'w') as fid:
    for k,v in cd.items():
      fid.write('%s = %s\n'%(k,v))
  

# ----------------------------------------------------------------
#
# find default settings file
#
#
def defaultfile():
  prefix=os.path.dirname(os.path.dirname(os.path.realpath(sys.argv[0])))
  home= os.path.expanduser("~")
  name='ec-frame'
  dp=[os.path.join(prefix,'etc',name+'.conf'),
      os.path.join(home,'.'+name),
      os.path.join(cwd,name+'.conf'),
      os.path.join(cwd,'src','default.conf')]
  df=None
  for p in dp:
    logging.debug('probing defaults file %s'%p)
    if df is None and os.path.isfile(p):
      logging.debug('defaults file found')
      df=p
  if df is None:
    raise  EnvironmentError
  else:
    return df  
    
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
#def find_files(path,names):
#  # make names a non-empty list 
#  if names is None: 
#    names=['']
#  elif isinstance(names,str):
#    names=[names]
#  elif len(names) == 0: 
#    names=['']
#  # now iterate names  
#  file_list=[]
#  for name in names:
#    pattern=os.path.join(path,name)
#    logging.debug('searching for "%s"'%pattern)
#    # if filename exists in RawDir   
#    if os.path.exists(pattern):
#      # if it is a file -> use only this one
#      if os.path.isfile(pattern):
#        file_list=file_list+[pattern]
#        logging.debug('found data file %s'%pattern)
#      # if it is a dir -> use all files in this dir (but no recursion) 
#      elif os.path.isdir(pattern):
#        new_list=os.listdir(pattern)
#        logging.debug('found %i data files in %s'%(len(new_list),pattern))
#        for file in new_list:
#          file_list.append(os.path.join(pattern,file))
#    # if RawDir filename does not exist, assume its a glob pattern
#    else:       
#      new_list=[]
#      for file in glob.glob(pattern):
#        if os.path.isfile(file):
#          new_list.append(file)
#      logging.debug('found %i data files matching %s'%(len(new_list),pattern))
#      file_list=file_list+new_list
#  logging.debug('found %i files in total'%len(file_list))
#  # check if files are in TOA5-format:
#  toa5_list = [x for x in file_list if toa5_check_file(x)]
#  logging.debug('found %i files in TOA5 format'%len(toa5_list))
#  return toa5_list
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
    # if filename exists in RawDir   
    if os.path.exists(pattern):
      # if it is a file -> use only this one
      if os.path.isfile(pattern):
        file_list=file_list+[name]
        logging.debug('found data file %s'%pattern)
      # if it is a dir -> use all files in this dir (but no recursion) 
      elif os.path.isdir(pattern):
        new_list=os.listdir(pattern)
        logging.debug('found %i data files in %s'%(len(new_list),pattern))
        for file in new_list:
          file_list.append(os.path.join(name,file))
    # if RawDir/filename does not exist, assume its a glob pattern
    else:       
      new_list=[]
      for file in glob.glob(pattern):
        if os.path.isfile(file):
          new_list.append(os.path.relpath(file,path))
      logging.debug('found %i data files matching %s'%(len(new_list),pattern))
      file_list=file_list+new_list
  logging.debug('found %i files in total'%len(file_list))
  # check if files are in TOA5-format:
  toa5_list = [x for x in file_list if toa5_check_file(os.path.join(path,x))]
  logging.debug('found %i files in TOA5 format'%len(toa5_list))
  return toa5_list


# ################################################################
#
# main processing
#
def main(defaults,arglist):

#    logging.getLevelName(logging.getLogger().getEffectiveLevel())

  logging.debug('working directory: %s'%os.getcwd())
  logging.debug('run_action selected: "%s"'%arglist['run_action'])  
  #
  # split arlist into inetrnal variables and options
  #
  action=arglist['run_action']
  
  # if no config file name was on the command line use default
  if arglist['ConfName'] is None:
    ConfName=os.path.join(cwd,defaults['ConfName'])
  else:
    ConfName=arglist['ConfName']

  # collect config from files:
  conf=defaults.copy()
  if action in ['run','update']:   
    logging.info('reading configuration from %s'%ConfName)
    # use defaults and update option that are in file ConfName
    conf.update(read_conf_file(ConfName))
  elif action in ['make']:
    # use defaults
    pass #conf=defaults
  else:
    logging.critical('internal error: unkown action "%s"'%action)
    raise ValueError

  # apply command line options to config
  if action in ['update','make']:
    for i in all_options:
      if arglist[i] is not None: 
        logging.debug('applying cmdline option: %s = %s'%(i,arglist[i]))
        conf[i]=arglist[i]

  #  
  # replace any glob patterns by file names
  #
  # shorthands:
  RawDir =conf['RawDir']
  RawFastData=conf['RawFastData']
  RawSlowData=conf['RawSlowData']
   
  #
  # test if RawDir exists  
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
  list_fast=find_files(RawDir,RawFastData)
  # quit if nothing is found
  if len(list_fast) == 0 :
    logging.critical('no fast-data files found')
    quit()
  else:
    logging.info('found %i fast-data files'%len(list_fast))
  conf['RawFastData']=' '.join(list_fast)
  logging.debug('RawFastData="%s"'%conf['RawFastData'])
    
  #  
  # create slow-data file list (expand patterns)
  if RawSlowData==['']:
    list_slow=list_fast
    logging.info('using fast-data files as slow-data files)')
  else:
    list_slow=find_files(RawDir,RawSlowData)
  # quit if nothing is found
  if len(list_slow) == 0 :
    logging.critical('no slow-data files found')
    quit()
  else:
    logging.info('found %i slow data files'%len(list_slow))
  conf['RawSlowData']=' '.join(list_slow)
  logging.debug('RawSlowData="%s"'%conf['RawSlowData'])  
  
  #
  # write minimized config file
  #
  changed=[]
  for i in sorted(defaults): 
    if defaults[i] != conf[i]: 
      print i,defaults[i],' =//= ',conf[i]
      changed.append(i)
  write_conf_file(ConfName,sub_dict(conf,changed))
          
    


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
def command_line_parser(defaults):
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
    i.add_argument('-f', '--RawFastData', dest='RawFastData', nargs='+',
                        help='fast (high frequency) data files: given as'+
                        'one or more filenames, wildcard pattern, or '+
                        'a sub-directory of RawDir (for all files within)'+
                        '[%s]'%defaults['RawFastData'],
                        metavar='FILE')
    i.add_argument('-s', '--RawSlowData', dest='RawSlowData', nargs="+",
                        help='fast (high frequency) data files: given as'+
                        'one or more filenames, wildcard pattern, or '+
                        'a sub-directory of RawDir (for all files within)'+
                        '[%s]'%defaults['RawSlowData'],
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

  # make sure all options are there
  for i in all_options:
    if not i in arglist: arglist[i]=None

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
  defaults=read_conf_file(defaultfile())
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
  main(defaults,arglist)

    
# ----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
    user_interface()
