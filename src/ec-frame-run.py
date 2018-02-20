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
import datetime as dt
import dateutil.parser
import pytz
import io,sys
import re
import os,glob
import logging
import subprocess
import tempfile

try:
  import wx
  import wx.wizard
  import wx.calendar
  from wx.lib.masked import TimeCtrl
  have_wx=True
  global imagepath
except:
  have_wx=False  
  
try:
  import matplotlib as mpl
  mpl.use('WXAgg')
  from matplotlib.backends.backend_wxagg import FigureCanvasWxAgg as FigureCanvas
#  from matplotlib.backends.backend_wx import NavigationToolbar2Wx
  from mpl_toolkits.basemap import Basemap as Basemap
  import numpy as np
  have_mpl=True
except:
  have_mpl=False  


verb=logging.DEBUG
logging.basicConfig(level=verb)
home= os.path.expanduser("~")
package_name='ec-frame'
cwd= os.getcwd()
prefix=os.path.dirname(os.path.dirname(os.path.realpath(sys.argv[0])))
global command
  
ApCodes=['Not present',
         'CSATSonic','TCouple','CampKrypton','Pt100','Psychro',
         'Son3Dcal', 'MierijLyma', 'LiCor7500', 'KaijoTR90',
         'KaijoTR61', 'GillSolent', 'GenericSonic']
ApType={'Not present':'Select'
       ,'CSATSonic':'Sonic'
       ,'TCouple':'Thermo'
       ,'CampKrypton':'Hygro'
       ,'Pt100':'Thermo'
       ,'Psychro':'Hygro'
       ,'Son3Dcal':'Sonic'
       ,'MierijLyma':'Hygro'
       ,'LiCor7500':'Hygro'
       ,'KaijoTR90':'Sonic'
       ,'KaijoTR61':'Sonic'
       ,'GillSolent':'Sonic'
       ,'GenericSonic':'Sonic'
       }
ApCompany={'Not present':'',
       'CSATSonic':'Campbell Scientific'
       ,'TCouple':'generic'
       ,'CampKrypton':'Campbell Scientific Inc'
       ,'Pt100':'generic'
       ,'Psychro':'generic'
       ,'Son3Dcal':'various'
       ,'MierijLyma':'Mierij Meteo BV'
       ,'LiCor7500':'LiCor Inc'
       ,'KaijoTR90':'Sonic Corporation (ex Kaijo Denki)'
       ,'KaijoTR61':'Sonic Corporation (ex Kaijo Denki)'
       ,'GillSolent':'Gill Instruments'
       ,'GenericSonic':''
       }
ApMake={'Not present':''
       ,'CSATSonic':'CSAT3'
       ,'TCouple':'Thermocouple'
       ,'CampKrypton':'KH20'
       ,'Pt100':'Pt100'
       ,'Psychro':'Psychrometer'
       ,'Son3Dcal':'KNMI-calibrated'
       ,'MierijLyma':'Lyman-alpha hygrometer'
       ,'LiCor7500':'Li-7500'
       ,'KaijoTR90':'TR90-AH probe'
       ,'KaijoTR61':'TR-61 probe'
       ,'GillSolent':'Gill Solent'
       ,'GenericSonic':'3-D Sonic Anemometer'
       }
ApPath={'Not present':0
       ,'CSATSonic':0.10
       ,'TCouple':None
       ,'CampKrypton':0
       ,'Pt100':None
       ,'Psychro':None
       ,'Son3Dcal':0
       ,'MierijLyma':0
       ,'LiCor7500':0.10
       ,'KaijoTR90':0.05
       ,'KaijoTR61':0
       ,'GillSolent':0
       ,'GenericSonic':-1
       }
#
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
# remove quotes around a string
#
def isglob(string):
  if ( '*' in string or
       '?' in string or 
      ( '[' in string and  ']' in string )):
    return True
  else:
    return False
# ----------------------------------------------------------------
#
# get subset of a dict
# (https://www.safaribooksonline.com/library/view/python-cookbook-2nd/0596007973/ch04s14.html)
#
def sub_dict(somedict, somekeys, default=None):
  return dict([ (k, somedict.get(k, default)) for k in somekeys ])
# ----------------------------------------------------------------
#
# convert between degrees (float) into degree/minutes/seconds
#
def deg2dms(deg):
  m,s = divmod(deg*3600,60)
  d,m = divmod(m,60)
  return (d,m,s)
def dms2deg(d,m,s):
  deg = float(d) + float(m)/60. + float(s)/3600.
  return deg
# ----------------------------------------------------------------
#
# read config file that contains no sections
# (http://stackoverflow.com/questions/2819696/parsing-properties-file-in-python/28563058#28563058)
#
def read_conf_file(f):
  logging.debug('parsing config file %s'%f)
  with open(f,'r') as fid:
    content=fid.readlines()
  cd={} 
  for line in content:
    l = uncomment(line.strip())
    if '=' in l:
      k,v=l.split('=',2)
      cd[k.strip()]=v.strip()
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
# find GUI images
#
#
def find_imagepath():
  home= os.path.expanduser("~")
  pp=[os.path.join(prefix,'share',package_name,'images'),
      os.path.join(home,package_name,'images'),
      os.path.join(cwd,'..','images')
      ]
  ip=None
  for p in pp:
    logging.debug('probing image path %s'%p)
    if ip is None and os.path.isdir(p):
      if os.path.isfile(os.path.join(p,'gui-image_text.png')):
        logging.debug('probing image %s'%os.path.join(p,'gui-image_text.png'))
        logging.debug('images path found')
        ip=p
  if ip is None:
    raise  EnvironmentError
  else:
    return ip


# ----------------------------------------------------------------
#
# find default settings file
#
#
def conf_default():
  mydir=os.path.dirname(os.path.realpath(__file__))
  dp=[os.path.join(cwd,'default.conf'),
      os.path.join(home,'.'+package_name),
      os.path.join('/etc',package_name+'.conf'),
      os.path.join(prefix,'share',package_name,'default.conf'),
      os.path.join(mydir,'default.conf')
     ]
  df=None
  for p in dp:
    logging.debug('probing defaults file %s'%p)
    if df is None and os.path.isfile(p):
      logging.debug('defaults file found')
      df=p
      break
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
# break cvs(TOA5) line into fields
#
def getfields(line):
  #
  #  split line read from file into fields
  #
  line=line.replace('\n', '')
  fields=line.split(',')
  for i in range(0, len(fields)):
      fields[i]=fields[i].replace('"', '')
  return fields
  
# ----------------------------------------------------------------
#
# get TOA5-file header information
#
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
# ----------------------------------------------------------------
#
# get TOA5-file time information
#
def toa5_get_times(filename,count=False):
  with io.open(filename, 'rb') as fid:
    # skip header
    for i in range(4):
      fid.readline()
    first_line=fid.readline()
    if count:
      n=1
      for l in fid.readlines():
        last_line=l
        n+=1
    else:
      last_line=None
      offs = -100
      while last_line is None:
          fid.seek(offs, os.SEEK_END)
          lines = fid.readlines()
          if len(lines)>1:
              last_line = lines[-1]
          else:
            offs *= 2
    first=getfields(first_line)[0]
    last=getfields(last_line)[0]
    if count:
      info=[first,last,n]
    else:
      info=[first,last]
  return info

# ----------------------------------------------------------------
#
# get time information from a list of files
#
#
def get_time_info(d,fl):
  time_range=[dt.datetime.now(pytz.UTC),dt.datetime(1970,01,01,00,00,00,00,pytz.UTC)]
  files=[os.path.join(d,x) for x in fl]
  for f in files:
    fs=toa5_get_times(f)
    ft=[ dateutil.parser.parse(x[0:16]+':00 UTC') for x in fs ]
    time_range[0]=min(time_range[0],ft[0])
    time_range[1]=max(time_range[1],ft[1])
  return time_range
# ----------------------------------------------------------------
#
# convert string to time interval
#
def string_to_interval(string):
  suffix=''
  try:
    interval=float(string)
  except:
    if string is None or len(string) <= 1:
      raise ValueError('missing number in time interval string: %s'%string)
    else:
      suffix=string[-1]
      number=string[:-1]
  try:
    interval=float(number)
  except:
      raise ValueError('incomprehensible time interval string: %s'%number)
  if suffix=='':
    #seconds (implicit)
    factor=1
  elif suffix=='s':
    #seconds (explicit)
    factor=1
  if suffix=='m':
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
    print 's',suffix
    raise ValueError('unkown time unit "%s" in time interval string: %s'%(suffix,string))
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

# ----------------------------------------------------------------
#
# return a complete parameter list
# i.e. contains all params from default with all changes from arglist applied
# note: params in arglist that do not occur in defaults are DISCARDED
#
def conf_complete(defaults,arglist):
  conf=defaults.copy()
  for i in arglist:
    if i in defaults and arglist[i] is not None: 
      logging.debug('not completing option: %s = %s'%(i,arglist[i]))
      conf[i]=arglist[i]
  return conf
  
# ----------------------------------------------------------------
#
# replace all values in old config by values in arglist
# note: params in arglist that do not occur in old config are APPENDEND
#
def conf_apply(old,arglist):
  conf=old.copy()
  for i in arglist:
    if arglist[i] is not None: 
      logging.debug('applying option: %s = %s'%(i,arglist[i]))
      conf[i]=arglist[i]
  return conf
  
# ----------------------------------------------------------------
#
# return a reduced parameter list
# i.e. contains only params that have values different from their
# default values
# note: params in arglist that do not occur in defaults are DISCARDED
#
def conf_reduce(defaults,arglist):
  #
  # copy
  conf=arglist.copy()
  #
  # find parameters with non-default values
  #
  changed=[]
  for i in sorted(defaults): 
    if i in arglist:
      if defaults[i] != conf[i]: 
        logging.info('not reducing option %s: %s [%s]'%(str(i),conf[i],defaults[i]))
        changed.append(i)
  return sub_dict(conf,changed)
  
# ----------------------------------------------------------------
#
# replaces glob patterns in configuration by list of filenames
#
def conf_glob(parlist):
  conf=parlist.copy()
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

  return conf  

# ----------------------------------------------------------------
#
# write (minimized) config file
#
# if filename is None the file is name named after parameter ConfName
#                     and is written to the current directory 
# if full=True all parameters are written
# if full=False(default) only parameters that are changed 
#                        from their default values are written 
#
def conf_write(defaults,conf,ConfName=None,full=False): 
  #
  # file name priority:
  # 1) function argument
  # 2) setting in conf
  # 3) setting in defaults
  #
  if ConfName is None:
    if 'ConfName' in conf.keys():
      ConfName=conf['ConfName']
    else:
      ConfName=defaults['ConfName']
  #
  # write full or minimized config ?
  #    
  if full == True:
    c = conf
  elif full == False:
    c = conf_reduce(defaults,conf)
  else:
    raise TypeError('parameter "full" must be True or False')
  write_conf_file(ConfName, c)

# ----------------------------------------------------------------
#
# calculate and write planar-fit interval file
#
def plfit_interval(defaults,conf):
  #
  # datetime.datetime
  logging.debug('DateBegin: %s'%unquote(conf['DateBegin']))
  DateBegin=dateutil.parser.parse(unquote(conf['DateBegin']))
  DateEnd=dateutil.parser.parse(unquote(conf['DateEnd']))
  # days
  PlfitInterval=float(unquote(conf['PlfitInterval']))
  plfitdelta=dt.timedelta(days=PlfitInterval)
  # file name 
  PlfIntName=unquote(conf['PlfIntName'])
  Parmdir=unquote(conf['Parmdir'])
  plfitfile=os.path.join(Parmdir,PlfIntName)  
  
  breaks=[]
  dateptr=DateBegin
  while dateptr < DateEnd:
    breaks.append(dateptr)
    if dateptr+plfitdelta > DateEnd:
      breaks.append(DateEnd)
      dateptr=DateEnd
    else:
      dateptr += plfitdelta
    
  # write all values
  with open(plfitfile,'w') as fid:
    for i in range(len(breaks)-1):
#year included      
#      b1=breaks[i].strftime('%y%j %H %M')
#      b2=breaks[i+1].strftime('%y%j %H %M')
# no year included    
      b1=breaks[i].strftime('  %j %H %M')
      b2=breaks[i+1].strftime('  %j %H %M')
      fid.write('%s %s\n'%(b1,b2))

# ################################################################
#
# main processing
#
def run_progs(conf,conffile,app=None):
  global proc
  p=0
  ec_progs = [unquote(conf[x]) for x in ['ec_pre','ec_fit','ec_calc','ec_post']]
  for ec in ec_progs:  
    cmdl=' '.join([ec,conffile])
    f_conf=open(conffile,'r')
    if app is not None:
      print 'command line: "%s"'%cmdl
    else:
      logging.info('#'*60)
      logging.info('#')
      logging.info('running "%s"'%cmdl)
      logging.info('#')
      logging.info('#'*60)
    proc = subprocess.Popen(cmdl,
                        stdin=f_conf,    
                        stdout=subprocess.PIPE,
                        stderr=subprocess.STDOUT,
                        shell=True)
    while True:
      if app is not None: 
        wx.Yield()
      line = proc.stdout.readline()
      if line.strip() == "":
          pass
      else:
          print line.strip()
      if not line: break
    proc.wait()
    f_conf.close()
    del(proc)
    if app is not None: 
      p=p+100/len(ec_progs)
      app.window.progress.SetValue(p)
    
   
# ----------------------------------------------------------------
#
# command line interface
#
def command_line_parser(defaults):
  #read command line
  parser = argparse.ArgumentParser(description='Run eddy-covariance'+
                       ' processing by ECPACK/EC-FRAME')
  subparsers = parser.add_subparsers(dest='run_command')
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

  all_options=['AvgInterval','ConfName','DateBegin','DateEnd',
            'RawDir','RawFastData','RawSlowData',
            'OutDir','PlfitInterval']
  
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

  #set command
  if arglist['run_command'] != None:
    command=arglist['run_command']
  else:
    command='make'
  del(arglist['run_command'])

  # convert averaging string into seconds
  if 'avgstring' in arglist and arglist['avgstring'] != None:
    logging.debug('got averaging string "%s"'%arglist['avgstring'])
    arglist['AvgInterval']=string_to_interval(arglist['avgstring'])
    logging.debug('converted to AvgInterval=%is'%arglist['AvgInterval'])
    del(arglist['avgstring'])
  else:
    arglist['AvgInterval']=None    

  # convert planarfit interval string into seconds
  if 'plfitstring' in arglist and arglist['plfitstring'] != None:
    logging.debug('got planar-fit interval string "%s"'%arglist['plfitstring'])
    arglist['PlfitInterval']=string_to_interval(arglist['plfitstring'])
    logging.debug('converted to PlfitInterval=%is'%arglist['PlfitInterval'])
    del(arglist['plfitstring'])
  else:
    arglist['PlfitInterval']=None    

  # make sure all options are there
  for i in all_options:
    if not i in arglist: arglist[i]=None

  for k,v in arglist.items():
    logging.debug('arglist: %s = %s'%(k,v))
    
  return arglist,command
   
# ----------------------------------------------------------------
#
# graphical interface  using wxpython 
#
# ----------------------------------------------------------------
def ErrorBox(parent, message, caption = 'Error!'):
  dlg = wx.MessageDialog(parent, message, caption, wx.OK | wx.ICON_WARNING)
  dlg.ShowModal()
  dlg.Destroy()
  return
def WarningBox(parent, message, caption = 'Warning!'):
  dlg = wx.MessageDialog(parent, message, caption, wx.OK | wx.ICON_WARNING)
  result=dlg.ShowModal()
  dlg.Destroy()
  return ( result == wx.ID_OK )
def Font_Title():
  font=wx.SystemSettings_GetFont(wx.SYS_SYSTEM_FONT)
  font.SetPointSize(18)
  font.SetWeight(wx.BOLD)
  return font
def Font_bf():
  font=wx.SystemSettings_GetFont(wx.SYS_SYSTEM_FONT)
  font.SetWeight(wx.FONTWEIGHT_BOLD)
  return font
def Font_em():
  font=wx.SystemSettings_GetFont(wx.SYS_SYSTEM_FONT)
  font.SetStyle(wx.FONTSTYLE_SLANT)
  font.SetWeight(wx.FONTWEIGHT_BOLD)
  return font
   
# ----------------------------------------------------------------
class Page_Welcome(wx.wizard.WizardPageSimple):

  conf_read=None
  conf_write=None

  #----------------------------------------------------------------------
  def __init__(self, parent):
    """Constructor"""
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    
 
    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Weclome to EC-PeT')
    self.title.SetFont(Font_Title())
    self.info = wx.StaticText(self, wx.ID_ANY, 'This wizard will guide you '+
      'creating a configuration and run it.\n'+
      'If you have preexisting configuration and want to modify it,\n'+
      'select an appropriate option below, else press "Next".')
    self.info.SetFont(wx.Font(12, wx.SWISS, wx.NORMAL, wx.NORMAL))
    
    self.rbx_defs=wx.RadioBox(self, wx.ID_ANY, label='Configuration',
                              choices=['make new configuration',
                                       'modify existing configuration file',
                                       'copy and edit existing configuration'],
                              style=wx.RA_VERTICAL)

    self.box_conf_read = wx.StaticBox(self, wx.ID_ANY,label="Pre-existing configuration")
    self.bsz_conf_read = wx.StaticBoxSizer(self.box_conf_read,wx.VERTICAL)
    self.desc_conf_read = wx.StaticText(self, wx.ID_ANY, 
        'Select a configuration file you want to read:')
    self.sizer_conf_read = wx.BoxSizer(wx.HORIZONTAL)
    self.txc_conf_read = wx.TextCtrl(self,wx.ID_ANY,size=(480,-1),
                                style=wx.TE_RIGHT)
    self.btn_conf_read = wx.Button(self,wx.ID_ANY, 'Browse')
        
    self.box_conf_write = wx.StaticBox(self, wx.ID_ANY,label="Configuration to create")
    self.bsz_conf_write = wx.StaticBoxSizer(self.box_conf_write,wx.VERTICAL)
    self.desc_conf_write = wx.StaticText(self, wx.ID_ANY, 
        'Select name and directory of the configuration to create:\n'+
        'Note: the directory chosen here will be the working \n'+
        'directory, where other auxiliary files will be created.')
    self.sizer_conf_write = wx.BoxSizer(wx.HORIZONTAL)
    self.txc_conf_write = wx.TextCtrl(self,wx.ID_ANY,size=(480,-1),
                                style=wx.TE_RIGHT)
    self.btn_conf_write = wx.Button(self,wx.ID_ANY, 'Browse')

    
    # assemble the page    
    self.SetSizer(self.right_sizer)
    self.right_sizer.Add(self.title, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    self.right_sizer.Add(self.info, 0, wx.EXPAND|wx.ALL, 5)
    self.right_sizer.AddSpacer((-1,10))
    self.right_sizer.Add(wx.StaticLine(self, -1), 0, wx.EXPAND|wx.ALL, 5)

    self.right_sizer.AddSpacer((-1,10))
    self.right_sizer.Add(self.rbx_defs, 0, wx.EXPAND|wx.ALL, 5)
    self.right_sizer.AddSpacer((-1,10))

    self.right_sizer.Add(self.bsz_conf_read, 0, wx.EXPAND|wx.ALL, 5)    
    self.bsz_conf_read.Add(self.desc_conf_read, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_conf_read.Add(self.sizer_conf_read, 0, wx.EXPAND|wx.ALL, 5)
    self.sizer_conf_read.Add(self.txc_conf_read)
    self.sizer_conf_read.Add(self.btn_conf_read)

    self.right_sizer.Add(self.bsz_conf_write, 0, wx.EXPAND|wx.ALL, 5)    
    self.bsz_conf_write.Add(self.desc_conf_write, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_conf_write.Add(self.sizer_conf_write, 0, wx.EXPAND|wx.ALL, 5)
    self.sizer_conf_write.Add(self.txc_conf_write)
    self.sizer_conf_write.Add(self.btn_conf_write)
    
    self.right_sizer.Add(wx.StaticLine(self, -1), 0, wx.EXPAND|wx.ALL, 5)

    # event bindings
    self.Bind(wx.EVT_RADIOBOX, self.Update, self.rbx_defs)
    self.Bind(wx.EVT_BUTTON, self.browse_conf_read, self.btn_conf_read)   
    self.Bind(wx.EVT_BUTTON, self.browse_conf_write, self.btn_conf_write)   
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
  
  def browse_conf_read(self, event):
    dlg = wx.FileDialog(self, message="Choose a file",
                        defaultDir=os.path.dirname(self.conf_read),
                        defaultFile=os.path.basename(self.conf_read),
                        style=wx.FD_OPEN)
    if dlg.ShowModal() == wx.ID_OK:
        self.conf_read = dlg.GetPath()
    dlg.Destroy()  # best to do this sooner than later
    self.Update()

  def browse_conf_write(self, event):
    dlg = wx.FileDialog(self, message="Choose a file",
                        defaultDir=os.path.dirname(self.conf_write),
                        defaultFile=os.path.basename(self.conf_write),
                        style=wx.FD_SAVE)
    if dlg.ShowModal() == wx.ID_OK:
        self.conf_write = dlg.GetPath()
    dlg.Destroy()  # best to do this sooner than later
    self.Update()

  def Update(self,event=0):
    if self.rbx_defs.GetSelection() == 0:
      self.right_sizer.Hide(self.bsz_conf_read,recursive=True)
      self.right_sizer.Show(self.bsz_conf_write,recursive=True)
      logging.debug('switch to make')
    elif self.rbx_defs.GetSelection() == 1:
      self.right_sizer.Show(self.bsz_conf_read,recursive=True)
      self.right_sizer.Hide(self.bsz_conf_write,recursive=True)
      logging.debug('switch to update')
    elif self.rbx_defs.GetSelection() == 2:
      self.right_sizer.Show(self.bsz_conf_read,recursive=True)
      self.right_sizer.Show(self.bsz_conf_write,recursive=True)
      logging.debug('switch to copy/edit')
    self.Layout()
    self.txc_conf_read.Value=self.conf_read
    self.txc_conf_write.Value=self.conf_write

  def Enter(self, event):
    self.conf_read=conf_default()
    self.conf_write=os.path.join(cwd,self.wizard.defaults['ConfName'])
    self.Update()
    
  def Leave(self, event):
    ok=True
    if not os.access(os.path.dirname(self.conf_write), os.W_OK):
      ErrorBox(self,'You dont have write access\n'+
               'to the selected directory')
      ok=False
    if ( self.rbx_defs.GetSelection() == 2 and
       self.conf_read == self.conf_write ):
        # copy existing -> conf_read and conf_write must be different
      ErrorBox(self,'Configuration files to read\n'+
                    'and to write are identical!')
      ok=False
    if ok:
      #
      # name of config file to write
      #
      if self.rbx_defs.GetSelection() == 1:
        # if modify existing
        self.conf_write=self.conf_read
      # if make (GetSelection() == 0)
      # or copy/edit (GetSelection() == 2):
      #   name has been give by user
      #
      # apply name and path of config to write:
      #
      self.wizard.guilist['ConfName']=os.path.dirname(self.conf_write)
      global cwd
      cwd=os.path.dirname(self.conf_write)
      os.chdir(cwd)
      #
      # read nod-deeault start values
      #
      if self.rbx_defs.GetSelection() in[1,2]:
        # if modify (GetSelection() == 1)::
        # or copy/edit (GetSelection() == 2):
        oldconf=conf_reduce(self.wizard.defaults,read_conf_file(self.conf_read))
        self.wizard.guilist=conf_apply(self.wizard.defaults,oldconf)
      # from here on command is like make
    else:
      event.Veto()

#----------------------------------------------------------------------
class Page_Dirs(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    
    
    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)

    self.title = wx.StaticText(self, wx.ID_ANY, 'Step1: Select directories')

    self.curdir_box = wx.StaticBox(self, wx.ID_ANY,label="Working Directory")
    self.curdir_bsz = wx.StaticBoxSizer(self.curdir_box,wx.VERTICAL)
    self.curdir_desc = wx.StaticText(self, wx.ID_ANY, 
        'All paths below are relative to this directory.')
    self.curdir_txt = wx.StaticText(self,wx.ID_ANY,cwd)


    self.rawdir_box = wx.StaticBox(self, wx.ID_ANY,label="RawDir")
    self.rawdir_bsz = wx.StaticBoxSizer(self.rawdir_box,wx.VERTICAL)
    self.rawdir_desc = wx.StaticText(self, wx.ID_ANY, 
        'Select directory, where the raw data are located:')
    self.rawdir_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.rawdir_txt = wx.TextCtrl(self,wx.ID_ANY,size=(480,-1),
                                style=wx.TE_RIGHT)
    self.rawdir_btn = wx.Button(self,wx.ID_ANY, 'Browse')

    self.datdir_box = wx.StaticBox(self, wx.ID_ANY,label="DatDir")
    self.datdir_bsz = wx.StaticBoxSizer(self.datdir_box,wx.VERTICAL)
    self.datdir_desc = wx.StaticText(self, wx.ID_ANY, 
        'Select directory, where intermediate data will be stored:')
    self.datdir_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.datir_txt = wx.TextCtrl(self,wx.ID_ANY,size=(480,-1),
                                style=wx.TE_RIGHT)
    self.datir_btn = wx.Button(self,wx.ID_ANY, 'Browse')

    self.outdir_box = wx.StaticBox(self, wx.ID_ANY,label="OutDir")
    self.outdir_bsz = wx.StaticBoxSizer(self.outdir_box,wx.VERTICAL)
    self.outdir_desc = wx.StaticText(self, wx.ID_ANY, 
        'Select directory, where the result files will be stored):')
    self.outdir_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.outdir_txt = wx.TextCtrl(self,wx.ID_ANY,size=(480,-1),
                                style=wx.TE_RIGHT)
    self.outdir_btn = wx.Button(self,wx.ID_ANY, 'Browse')

    # assemble the page    
    self.SetSizer(self.right_sizer)
    self.right_sizer.Add(self.title, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    self.right_sizer.Add(self.curdir_bsz, 0, wx.EXPAND|wx.ALL, 5)
    self.curdir_bsz.Add(self.curdir_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.curdir_bsz.Add(self.curdir_desc, 0, wx.EXPAND|wx.ALL, 5)


    self.right_sizer.Add(self.rawdir_bsz, 0, wx.EXPAND|wx.ALL, 5)
    self.rawdir_bsz.Add(self.rawdir_desc, 0, wx.EXPAND|wx.ALL, 5)
    self.rawdir_bsz.Add(self.rawdir_sizer, 0, wx.EXPAND|wx.ALL, 5)
#    self.rawdir_sizer.AddSpacer((120,-1))
    self.rawdir_sizer.Add(self.rawdir_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.rawdir_sizer.Add(self.rawdir_btn, 0, wx.ALL, 5)

    self.right_sizer.Add(self.datdir_bsz, 0, wx.EXPAND|wx.ALL, 5)
    self.datdir_bsz.Add(self.datdir_desc, 0, wx.EXPAND|wx.ALL, 5)
    self.datdir_bsz.Add(self.datdir_sizer, 0, wx.EXPAND|wx.ALL, 5)
#    self.datdir_sizer.AddSpacer((120,-1))
    self.datdir_sizer.Add(self.datir_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.datdir_sizer.Add(self.datir_btn, 0, wx.ALL, 5)

    self.right_sizer.Add(self.outdir_bsz, 0, wx.EXPAND|wx.ALL, 5)
    self.outdir_bsz.Add(self.outdir_desc, 0, wx.EXPAND|wx.ALL, 5)
    self.outdir_bsz.Add(self.outdir_sizer, 0, wx.EXPAND|wx.ALL, 5)
#    self.outdir_sizer.AddSpacer((120,-1))
    self.outdir_sizer.Add(self.outdir_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.outdir_sizer.Add(self.outdir_btn, 0, wx.ALL, 5)
    self.right_sizer.Add(wx.StaticLine(self, -1), 0, wx.EXPAND|wx.ALL, 5)

    # set design
    self.title.SetFont(Font_Title())
    self.curdir_txt.SetFont(Font_em())
    
    # event bindings
    self.Bind(wx.EVT_BUTTON, self.rawdir_browse, self.rawdir_btn)   
    self.Bind(wx.EVT_BUTTON, self.datir_browse, self.datir_btn)   
    self.Bind(wx.EVT_BUTTON, self.outdir_browse, self.outdir_btn)   
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    

  def rawdir_browse(self, event):
    dlg = wx.DirDialog(self, message="Choose a directory", \
                        defaultPath=os.path.join(cwd,self.wizard.guilist['RawDir']))
    if dlg.ShowModal() == wx.ID_OK:
        self.wizard.guilist['RawDir'] = os.path.relpath(dlg.GetPath(),cwd)
    dlg.Destroy()  # best to do this sooner than later
    self.Update()

  def datir_browse(self, event):
    dlg = wx.DirDialog(self, message="Choose a directory", \
                        defaultPath=os.path.join(cwd,self.wizard.guilist['DatDir']))
    if dlg.ShowModal() == wx.ID_OK:
        self.wizard.guilist['DatDir'] = os.path.relpath(dlg.GetPath(),cwd)
    dlg.Destroy()  # best to do this sooner than later
    self.Update()

  def outdir_browse(self, event):
    dlg = wx.DirDialog(self, message="Choose a directory", \
                        defaultPath=os.path.join(cwd,self.wizard.guilist['OutDir']))
    if dlg.ShowModal() == wx.ID_OK:
        self.wizard.guilist['OutDir'] = os.path.relpath(dlg.GetPath(),cwd)
    dlg.Destroy()  # best to do this sooner than later
    self.Update()

  def Enter(self, event=0):
    logging.debug('Actual working directory:'+str(os.getcwd()))
    self.curdir_txt.SetLabel(cwd)
    self.Update()
    
  def Update(self, event=0):
    self.rawdir_txt.ChangeValue(self.wizard.guilist['RawDir'])
    self.datir_txt.ChangeValue(self.wizard.guilist['DatDir'])
    self.outdir_txt.ChangeValue(self.wizard.guilist['OutDir'])


#----------------------------------------------------------------------
class Page_Files(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    
 
    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)

    self.title = wx.StaticText(self, wx.ID_ANY, 'Step2: Select raw data files')
    self.patfast_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.patfast_lbl = wx.StaticText(self, wx.ID_ANY, 'Filter:')
    self.patfast_txt = wx.TextCtrl(self,wx.ID_ANY,size=(300,-1))
    self.patfast_btn = wx.Button(self,wx.ID_ANY, 'Apply')
    self.rawfast_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.rawfast_list = wx.ListCtrl(self,wx.ID_ANY,size=(360,180),
                                  style=wx.LC_REPORT)
    self.rawfast_list.InsertColumn(0,'Fast raw data files',wx.LIST_AUTOSIZE)
    self.patslow_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.patslow_lbl = wx.StaticText(self, wx.ID_ANY, 'Filter:')
    self.patslow_txt = wx.TextCtrl(self,wx.ID_ANY,size=(300,-1))
    self.patslow_btn = wx.Button(self,wx.ID_ANY, 'Apply')
    self.rawslow_chk = wx.CheckBox(self,wx.ID_ANY,size=(120,-1), label='Use different\nfiles for slow\n(refercence)\ndata:')
    self.rawslow_chk.SetValue(True)
    self.rawslow_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.rawslow_list = wx.ListCtrl(self,wx.ID_ANY,size=(360,180),
                                  style=wx.LC_REPORT)
    self.rawslow_list.InsertColumn(0,'Slow raw data files',wx.LIST_AUTOSIZE)

    # assemble the page    
    self.SetSizer(self.right_sizer)
    self.right_sizer.Add(self.title, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    self.right_sizer.Add(self.patfast_sizer)
    self.patfast_sizer.AddSpacer((120,-1))
    self.patfast_sizer.Add(self.patfast_lbl, 0, wx.ALL, 5)
    self.patfast_sizer.Add(self.patfast_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.patfast_sizer.Add(self.patfast_btn, 0, wx.ALL, 5)
    self.right_sizer.Add(self.rawfast_sizer)
    self.rawfast_sizer.AddSpacer((120,-1))
    self.rawfast_sizer.Add(self.rawfast_list, 0, wx.EXPAND|wx.ALL, 5)
    self.right_sizer.Add(self.patslow_sizer)
    self.patslow_sizer.AddSpacer((120,-1))
    self.patslow_sizer.Add(self.patslow_lbl, 0, wx.ALL, 5)
    self.patslow_sizer.Add(self.patslow_txt, 0, wx.EXPAND|wx.ALL, 5)
    self.patslow_sizer.Add(self.patslow_btn, 0, wx.ALL, 5)
    self.right_sizer.Add(self.rawslow_sizer)
    self.rawslow_sizer.Add(self.rawslow_chk)
    self.rawslow_sizer.Add(self.rawslow_list, 0, wx.EXPAND|wx.ALL, 5)
    self.right_sizer.Add(wx.StaticLine(self, -1), 0, wx.EXPAND|wx.ALL, 5)

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.EVT_BUTTON, self.patfast_browse, self.patfast_btn)   
    self.Bind(wx.EVT_BUTTON, self.patslow_browse, self.patslow_btn)   
    self.Bind(wx.EVT_CHECKBOX, self.rawslow_toggle, self.rawslow_chk)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Update)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    
    # fill in initially
    self.Update()

  
  def rawfast_find(self):
    sandclock = wx.BusyCursor()
    files=find_files(self.wizard.guilist['RawDir'],self.wizard.guilist['RawFastData'].split(' '))
    self.rawfast_list.DeleteAllItems()
    for i in range(len(files)):
      logging.debug('rawfast_list:'+sorted(files)[i])
      self.rawfast_list.InsertStringItem(0,sorted(files)[i])    
      self.rawfast_list.Select(0,True)    
    self.rawfast_list.SetColumnWidth(0,wx.LIST_AUTOSIZE)  
    self.rawfast_list.Refresh()
    del sandclock

  def rawslow_find(self):
    sandclock = wx.BusyCursor()
    files=find_files(self.wizard.guilist['RawDir'],self.wizard.guilist['RawSlowData'].split(' '))
    self.rawslow_list.DeleteAllItems()
    for i in range(len(files)):
      logging.debug('rawslow_list:'+sorted(files)[i])
      self.rawslow_list.InsertStringItem(0,sorted(files)[i])    
      self.rawslow_list.Select(0,True)    
    self.rawslow_list.SetColumnWidth(0,wx.LIST_AUTOSIZE)  
    self.rawslow_list.Refresh()
    del sandclock

  def store_files(self,event):
    nf=self.rawfast_list.GetSelectedItemCount()
    ns=self.rawfast_list.GetSelectedItemCount()
    logging.debug('fast files selcted: '+str(nf))
    files=[]
    for i in range( self.rawfast_list.GetItemCount() ):
      if  self.rawfast_list.IsSelected(i):
        files.append(self.rawfast_list.GetItemText(i))
    self.wizard.guilist['RawFastData']=' '.join(files)
    logging.debug('slow files selcted: '+str(ns))
    files=[]
    for i in range( self.rawslow_list.GetItemCount() ):
      if  self.rawslow_list.IsSelected(i):
        files.append(self.rawslow_list.GetItemText(i))
    self.wizard.guilist['RawSlowData']=' '.join(files)
    
  def rawslow_toggle(self, event):
    checked=self.rawslow_chk.IsChecked()
    if not checked:
      self.wizard.guilist['RawSlowData']=self.wizard.guilist['RawFastData']
    self.Update()  

  def patfast_browse(self, event):
    self.wizard.guilist['RawFastData']=self.patfast_txt.GetValue()
    self.Update()

  def patslow_browse(self, event):
    self.wizard.guilist['RawSlowData']=self.patslow_txt.GetValue()
    self.Update()

  def Update(self, event=0):
        logging.debug('RawDir'+str(self.wizard.guilist['RawDir']))
        if isglob(self.wizard.guilist['RawFastData']):
          self.patfast_txt.ChangeValue(self.wizard.guilist['RawFastData'])
        elif self.wizard.guilist['RawFastData']=='': 
          self.patfast_txt.ChangeValue('*')
        else:
          self.patslow_txt.ChangeValue('')
        if isglob(self.wizard.guilist['RawSlowData']):
          self.patslow_txt.ChangeValue(self.wizard.guilist['RawSlowData'])
        elif self.wizard.guilist['RawSlowData']=='': 
          self.patslow_txt.ChangeValue('*')
        else:
          self.patfast_txt.ChangeValue('')
        self.rawfast_find()
        self.rawslow_find()
        logging.debug('rawslow_chk.IsChecked'+str(self.rawslow_chk.IsChecked()))
        if self.rawslow_chk.IsChecked():
          self.rawslow_list.Enable(True)
          self.rawslow_list.SetTextColour(wx.SystemSettings_GetColour(wx.SYS_COLOUR_WINDOWTEXT))
          self.patslow_txt.Enable(True)
          self.patslow_btn.Enable(True)
        else:  
          self.rawslow_list.Enable(False)
          self.rawslow_list.SetTextColour(wx.SystemSettings_GetColour(wx.SYS_COLOUR_GRAYTEXT))
          self.patslow_txt.Enable(False)
          self.patslow_btn.Enable(False)
        self.rawslow_list.Refresh()

  def Leave(self, event):
    if event.GetDirection() == True:
      # only brag around if were going foreward
      nf=self.rawfast_list.GetSelectedItemCount()
      ns=self.rawfast_list.GetSelectedItemCount()
      if nf == 0 or ns == 0:
        dlg = wx.MessageDialog(self,'No file(s) selected',
                               style=wx.OK)
        # why does ShowModal raise an exeption here
        # although it works fine ???
        try:
          dlg.ShowModal()
        except:
          pass
        dlg.Destroy()
        event.Veto()
        logging.debug('wizard page next blocked')
      else:
        self.store_files(event)
    else:
      pass
    
#----------------------------------------------------------------------
class Page_Columns(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    #definitions

    self.vars=['U','V','W','Tsonic','Tcouple','Humidity','CO2','Press',
               'diag','agc',
               'Tref','RelHum','Pref']
    self.var_type=['fast','fast','fast','fast','fast','fast','fast','fast',
                   'fast','fast',
                   'slow','slow','slow']
    self.var_desc=['eastward wind component',
                   'northward wind component',
                   'upward wind component',
                   'Sonic temperature',
                   'Fast Thermometer temperature',
                   'Water vapor density',
                   'CO2 density',
                   'Barometric pressure',
                   'CSAT diagnostic word',
                   'Li-7xxx diagnostic word',
                   'reference air temperature',
                   'reference relative himidity',
                   'reference barometric pressure']
    self.ivars=range(len(self.vars))
    self.var_para=[ self.var_type[i]+'fmt.'+self.vars[i]+'_col'
                    for i in self.ivars]
    self.fastcols=[]
    self.slowcols=[]

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step3: Select data columns')
    self.grid = wx.FlexGridSizer(rows=len(self.vars)+1, cols=4, hgap=5, vgap=5)
    self.tit_var=wx.StaticText(self, wx.ID_ANY, 'Symbol:')
    self.tit_typ=wx.StaticText(self, wx.ID_ANY, 'Type:')
    self.tit_dsc=wx.StaticText(self, wx.ID_ANY, 'Description:')
    self.tit_col=wx.StaticText(self, wx.ID_ANY, 'Select column:')
    self.txt_var=[]
    self.txt_typ=[]
    self.txt_dsc=[]
    self.box_col=[]
    for i in self.ivars:
      self.txt_var.append(wx.StaticText(self, wx.ID_ANY, self.vars[i])) 
      self.txt_typ.append(wx.StaticText(self, wx.ID_ANY, self.var_type[i])) 
      self.txt_dsc.append(wx.StaticText(self, wx.ID_ANY, self.var_desc[i])) 
      self.box_col.append(wx.ComboBox(self,   wx.ID_ANY,
                                             choices=[],
                                             style=wx.CB_DROPDOWN|wx.CB_READONLY )) 

    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    self.right_sizer.Add(self.grid, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    self.grid.Add(self.tit_var, 0, wx.ALIGN_LEFT|wx.ALL, 0)
    self.grid.Add(self.tit_typ, 0, wx.ALIGN_LEFT|wx.ALL, 0)
    self.grid.Add(self.tit_dsc, 0, wx.ALIGN_LEFT|wx.ALL, 0)
    self.grid.Add(self.tit_col, 0, wx.ALIGN_LEFT|wx.ALL, 0)
    for i in self.ivars:
      self.grid.Add(self.txt_var[i], 0, wx.ALIGN_LEFT|wx.ALL, 0)
      self.grid.Add(self.txt_typ[i], 0, wx.ALIGN_LEFT|wx.ALL, 0)
      self.grid.Add(self.txt_dsc[i], 0, wx.ALIGN_LEFT|wx.ALL, 0)
      self.grid.Add(self.box_col[i], 0, wx.ALIGN_LEFT|wx.ALL, 0)
    self.right_sizer.Add(wx.StaticLine(self, -1), 0, wx.EXPAND|wx.ALL, 5)

    # set design
    self.title.SetFont(Font_Title())
    self.tit_var.SetFont(Font_bf())
    self.tit_typ.SetFont(Font_bf())
    self.tit_dsc.SetFont(Font_bf())
    self.tit_col.SetFont(Font_bf())
    
    # event bindings
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    for i in self.ivars:
      self.Bind(wx.EVT_COMBOBOX, self.check_double, self.box_col[i])
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    
    # fill in initially


  def get_column_info(self):
    cols={}
    files=self.wizard.guilist['RawFastData'].split(' ')
    header=toa5_get_header(os.path.join(self.wizard.guilist['RawDir'],files[0]))
    cols['namefast']=header['column_names']
    cols['unitfast']=header['column_units']
    cols['smplfast']=header['column_sampling']
    cols['num_fast']=header['column_count']
    files=self.wizard.guilist['RawSlowData'].split(' ')
    header=toa5_get_header(os.path.join(self.wizard.guilist['RawDir'],files[0]))
    cols['nameslow']=header['column_names']
    cols['unitslow']=header['column_units']
    cols['smplslow']=header['column_sampling']
    cols['num_slow']=header['column_count']
    self.fastcols=[]
    for c in range(cols['num_fast']):
      self.fastcols.append('%02i: '%(c+1)+cols['namefast'][c])
    self.fastcols.append('(not present)')
    self.slowcols=[]
    for c in range(cols['num_slow']):
      self.slowcols.append('%02i: '%(c+1)+cols['nameslow'][c])
    self.slowcols.append('(not present)')
    
  def get_settings(self):
    for i in self.ivars:
      param_name=self.var_para[i]
      # must be zero based here !!
      setting=int(self.wizard.guilist[param_name])-1
      if self.var_type[i]=='fast':
        if setting <= 0:
          text=self.fastcols[-1]
        else:
          text=self.fastcols[setting]
      elif self.var_type[i]=='slow':
        if setting <= 0:
          text=self.slowcols[-1]
        else:
          text=self.slowcols[setting]
      else:
        raise TypeError
      self.box_col[i].SetValue(text)

  def store_settings(self):
    for i in self.ivars:
      param_name=self.var_para[i]
      # must be zero based here !!
      setting=int(self.wizard.guilist[param_name])-1
      if self.var_type[i]=='fast':
        text=self.box_col[i].GetValue()
        if text == self.fastcols[-1]:
          setting = -1
        else:
          setting=self.fastcols.index(text)+1
      elif self.var_type[i]=='slow':
        text=self.box_col[i].GetValue()
        if text == self.slowcols[-1]:
          setting = -1
        else:
          setting=self.slowcols.index(text)+1
      else:
        raise TypeError
      self.wizard.guilist[param_name]=str(setting)
      logging.debug(' '.join(['stored',param_name,str(setting)]))

  def check_double(self,event=0):
    double=False
    for t in ['fast','slow']:
      selected=[]
      for i in self.ivars:
        if self.var_type[i] == t:
          b = self.box_col[i]
          selected.append(b.GetValue())
        else:
          selected.append(None)
      for i in self.ivars:
        if selected[i] is None:
          pass
        elif selected.count(selected[i]) > 1:
          self.box_col[i].SetBackgroundColour(wx.RED)
          double=True
          logging.debug('column selection not unique '+selected[i])
        else:
          self.box_col[i].SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
    return double    

        
  def Enter(self,event):
    self.get_column_info()
    for i in self.ivars:
      self.box_col[i].Clear()
      if self.var_type[i]=='fast':
        for c in self.fastcols:
          self.box_col[i].Append(c)
      elif self.var_type[i]=='slow':
        for c in self.slowcols:
          self.box_col[i].Append(c)
      else:
        raise TypeError
    self.get_settings()        

  def Update(self, event):
    # get data
    self.get_settings()
 
  def Leave(self, event):
    if event.GetDirection() == True:
      # only brag around if were going foreward
      if self.check_double():
        dlg=wx.MessageDialog(self,'Warning: duplicate selections',
                                  style=wx.OK|wx.CANCEL)
        result = dlg.ShowModal()                          
        dlg.Destroy()
        ok = ( result == wx.ID_OK ) 
      else: 
        ok = True
      if ok:
        self.store_settings()
      else:
        event.Veto()
        logging.debug('wizard page next blocked')
    else:
      pass
    
        
# ----------------------------------------------------------------
# convert datetime.datetime to wx.DateTime
#
def dt2wx(dt):
  fmt="%Y-%m-%d %H:%M:%S"
  string=dt.strftime("%Y-%m-%d %H:%M:%S")
  wxt=wx.DateTime()
  wx.DateTime.ParseFormat(wxt,string,fmt)
  return wxt
#----------------------------------------------------------------------
class Page_Time(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    #definitions

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step4: Select time to process')
    self.radio_auto = wx.RadioBox(self, label='Processing begin/end times',
         choices=['automatic','set manually'], 
         majorDimension=1,
         style = wx.RA_SPECIFY_ROWS)
    self.box_time = wx.StaticBox(self, wx.ID_ANY,label="Manual selection")
    self.bsz_time = wx.StaticBoxSizer(self.box_time,wx.VERTICAL)
    self.grd_time = wx.FlexGridSizer(rows=3, cols=2, hgap=25, vgap=10)
    self.txtstart = wx.StaticText(self, wx.ID_ANY, 'Processing begin date')
    self.calstart = wx.calendar.CalendarCtrl(self, wx.ID_ANY,
         date=wx.DateTime.Now(),
         style=wx.calendar.CAL_MONDAY_FIRST|wx.calendar.CAL_SEQUENTIAL_MONTH_SELECTION)
    self.time_sizer_start = wx.BoxSizer(wx.HORIZONTAL)
    self.tx2start = wx.StaticText(self, wx.ID_ANY, 'begin time: ')
    self.spbstart = wx.SpinButton( self, wx.ID_ANY, style=wx.SP_VERTICAL )
    self.timstart = TimeCtrl(self, wx.ID_ANY,
         value = '00:00',
         style = wx.TE_PROCESS_TAB,
         format = '24HHMM',
         fmt24hr = True,
         displaySeconds = False,
         spinButton = self.spbstart)
    self.txtstop = wx.StaticText(self, wx.ID_ANY, 'Processing end date')
    self.calstop = wx.calendar.CalendarCtrl(self, wx.ID_ANY,
         date=wx.DateTime.Now(),
         style=wx.calendar.CAL_MONDAY_FIRST|wx.calendar.CAL_SEQUENTIAL_MONTH_SELECTION)
    self.time_sizer_stop = wx.BoxSizer(wx.HORIZONTAL)
    self.tx2stop = wx.StaticText(self, wx.ID_ANY, 'end time: ')
    self.spbstop = wx.SpinButton( self, wx.ID_ANY, style=wx.SP_VERTICAL )
    self.timstop = TimeCtrl(self, wx.ID_ANY,
         value = '00:00',
         style = wx.TE_PROCESS_TAB,
         format = '24HHMM',
         fmt24hr = True,
         displaySeconds = False,
         spinButton = self.spbstop)
    self.low_time = wx.BoxSizer(wx.VERTICAL)
    self.btn_time_guess = wx.Button(self, wx.ID_ANY,
                                    label='Guess from fast raw-data files')
    self.box_freq = wx.StaticBox(self, wx.ID_ANY,label="Measurement Rate")
    self.bsz_freq = wx.StaticBoxSizer(self.box_freq,wx.HORIZONTAL)
    self.lbl_freq = wx.StaticText(self, wx.ID_ANY,'Frequency (Hz):')
    self.txt_freq = wx.TextCtrl(self,value='0',size=(120,-1))
    self.btn_freq_guess = wx.Button(self, wx.ID_ANY,
                                    label='Guess from fast raw-data files')
    


    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, flag=wx.ALIGN_CENTRE|wx.ALL, border=5)
    self.right_sizer.Add(self.radio_auto, flag=wx.EXPAND)
    self.right_sizer.AddSpacer((15,15))
    self.right_sizer.Add(self.bsz_time, flag=wx.EXPAND)
    self.bsz_time.Add(self.grd_time, 0, wx.EXPAND|wx.ALL, 5)
    self.grd_time.Add(self.txtstart)
    self.grd_time.Add(self.txtstop)
    self.grd_time.Add(self.calstart, 0, wx.EXPAND|wx.ALL, 5)
    self.grd_time.Add(self.calstop, 0, wx.EXPAND|wx.ALL, 5)
    self.grd_time.Add(self.time_sizer_start, 0, wx.EXPAND|wx.ALL, 5)
    self.time_sizer_start.Add(self.tx2start)
    self.time_sizer_start.Add(self.timstart)
    self.time_sizer_start.Add(self.spbstart)
    self.grd_time.Add(self.time_sizer_stop, 0, wx.EXPAND|wx.ALL, 5)
    self.time_sizer_stop.Add(self.tx2stop)
    self.time_sizer_stop.Add(self.timstop)
    self.time_sizer_stop.Add(self.spbstop)
    self.bsz_time.Add(self.low_time, flag=wx.EXPAND)
    self.low_time.Add(self.btn_time_guess, flag=wx.ALIGN_CENTRE|wx.ALL)    

    self.right_sizer.AddSpacer((15,15))
    self.right_sizer.Add(self.bsz_freq, flag=wx.EXPAND)
    self.bsz_freq.Add(self.lbl_freq, flag=wx.EXPAND|wx.ALL, border=15)
    self.bsz_freq.Add(self.txt_freq, flag=wx.EXPAND|wx.ALL, border=15)
    self.bsz_freq.Add(self.btn_freq_guess, flag=wx.EXPAND|wx.ALL, border=15)
    

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    self.Bind(wx.EVT_RADIOBOX,self.onRadioBox,self.radio_auto)
    self.Bind(wx.calendar.EVT_CALENDAR_SEL_CHANGED,self.time_check,self.calstart)
    self.Bind(wx.calendar.EVT_CALENDAR_SEL_CHANGED,self.time_check,self.calstop)
    self.Bind(wx.lib.masked.EVT_TIMEUPDATE,self.time_check,self.timstart)
    self.Bind(wx.lib.masked.EVT_TIMEUPDATE,self.time_check,self.timstop)
    self.Bind(wx.EVT_BUTTON,self.time_guess,self.btn_time_guess)
    self.Bind(wx.EVT_TEXT,self.freq_check,self.txt_freq)
    self.Bind(wx.EVT_BUTTON,self.freq_guess,self.btn_freq_guess)
    
    # fill in initially
    #self.radio_auto.SetSelection(0)
    #self.onRadioBox(0)

  def time_check(self,event=0):
    ok=None
    DateTimestart = self.calstart.GetDate()
    DateTimestop = self.calstop.GetDate()
    DateTimestart += self.timstart.GetValue(as_wxTimeSpan=True)
    DateTimestop += self.timstop.GetValue(as_wxTimeSpan=True)
    if DateTimestart >= DateTimestop :
      logging.debug('begin datetime after end datetime')
      ok=False
      color=wx.RED
    else:
      ok=True
      color=wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW)
    self.calstart.SetBackgroundColour(color)
    self.calstop.SetBackgroundColour(color)
    self.timstart.SetBackgroundColour(color)
    self.timstop.SetBackgroundColour(color)
    return ok

  def freq_check(self,event=0):
    ok=None
    try:  
      f=float(self.txt_freq.GetValue())
    except:  
      self.txt_freq.SetBackgroundColour(wx.RED)
      logging.debug('non-numeric value entered for frequency')
      ok=False
    else:
      if f < 1 or f > 50 :
        self.txt_freq.SetBackgroundColour(wx.RED)
        logging.debug('frequency out of range 0.1..50 Hz')
        ok=False
      else:
        self.txt_freq.SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
        ok=True
    return ok
  
  def store_settings(self):
    if self.radio_auto.GetSelection() == 1 :
      DateTimestart = self.calstart.GetDate()
      DateTimestop = self.calstop.GetDate()
      DateTimestart += self.timstart.GetValue(as_wxTimeSpan=True)
      DateTimestop += self.timstop.GetValue(as_wxTimeSpan=True)
      self.wizard.guilist['DateBegin']=DateTimestart.Format('%Y-%m-%d %H:%M:%S')
      self.wizard.guilist['DateEnd']  = DateTimestop.Format('%Y-%m-%d %H:%M:%S')
    else:
      self.wizard.guilist['DateBegin'] = ''
      self.wizard.guilist['DateEnd']  = ''
    self.wizard.guilist['Par.FREQ'] = self.txt_freq.GetValue()

    logging.debug('stored DateBegin: %s'%self.wizard.guilist['DateBegin'])
    logging.debug('stored DateEnd  : %s'%self.wizard.guilist['DateEnd'])
    logging.debug('stored Par.FREQ : %s'%self.wizard.guilist['Par.FREQ'])

  def Enter(self, event):
    nix=wx.DateTime()
    nix.ParseDateTime('1970-01-01 00:00:00')
    
    db=wx.DateTime()
    if db.ParseDateTime(self.wizard.guilist['DateBegin']) != -1:
      pass
    elif db.ParseDate(self.wizard.guilist['DateBegin']) != -1:      
      pass
    else:
      db=nix
      self.wizard.guilist['DateBegin'] = ''
      
    de=wx.DateTime()
    if de.ParseDateTime(self.wizard.guilist['DateEnd']) != -1:
      pass
    elif db.ParseDate(self.wizard.guilist['DateEnd']) != -1:      
      pass
    else:
      de=nix
      self.wizard.guilist['DateEnd']  = ''
      
    logging.debug('found DateBegin: %s'%str(db))
    logging.debug('found DateEnd  : %s'%str(de))

    # no times specified in config:
    if db == nix and de == nix :
      logging.debug('switched to auto')
      self.radio_auto.SetSelection(0)
    # start AND end time specified in config:
    elif db != nix and de != nix :
      logging.debug('switched manual (both)')
      self.radio_auto.SetSelection(1)
      self.timstart.SetValue(db)
      self.calstart.SetDate(db)
    # only one date specified  
    else:
      logging.debug('switched manual (one)')
      self.time_guess()
      if db != nix: 
        self.calstart.SetDate(db)
        self.timstart.SetValue(db)
      if de != nix: 
        self.calstop.SetDate(de)
        self.timstop.SetValue(de)
        
    self.txt_freq.ChangeValue(self.wizard.guilist['Par.FREQ'])
    self.onRadioBox(0)
    
  def onRadioBox(self,event):
    if self.radio_auto.GetSelection() == 0:
      self.box_time.Disable()
      self.calstart.Disable()
      self.calstop.Disable()
      self.timstart.Disable()
      self.timstop.Disable()
      self.spbstart.Disable()
      self.spbstop.Disable()
      self.btn_time_guess.Disable()
    else:
      self.box_time.Enable()
      self.calstart.Enable()
      self.calstop.Enable()
      self.timstart.Enable()
      self.timstop.Enable()
      self.spbstart.Enable()
      self.spbstop.Enable()
      self.btn_time_guess.Enable()
  
  def time_guess(self, event=0):
    sandclock = wx.BusyCursor
    tr = get_time_info(self.wizard.guilist['RawDir'],
                       self.wizard.guilist['RawFastData'].split(' '))
    DateTimestart = dt2wx(tr[0])
    DateTimestop = dt2wx(tr[1])
    self.calstart.SetDate(DateTimestart)
    self.calstop.SetDate(DateTimestop)
    self.timstart.SetValue(DateTimestart)
    self.timstop.SetValue(DateTimestop)
    del sandclock

  def freq_guess(self, event):
    sandclock = wx.BusyCursor
    files=[os.path.join(self.wizard.guilist['RawDir'],x) for x in self.wizard.guilist['RawFastData'].split(' ')]
    fs=toa5_get_times(files[0],count=True)
    time_first=dateutil.parser.parse(fs[0][0:16]+':00 UTC')
    time_last=dateutil.parser.parse(fs[1][0:16]+':00 UTC')
    f_raw=(fs[2]-1)/(time_last-time_first).total_seconds()
    logging.debug('raw frequeny estimate %f'%f_raw)
    f=round(f_raw)
    self.txt_freq.SetValue('%3i'%f)
    del sandclock
    
 
  def Leave(self, event):
    if self.radio_auto.GetSelection() == 1 and not self.time_check():
      ErrorBox('beginning date/time is not earlier than end date/time')
      ok = False
    else: 
      ok = True
    if ok and not self.freq_check():
      ok = WarningBox('Warning: frequency out of range 0.1..50 Hz')
    else: 
      ok = True
    if ok:
      self.store_settings()
    else:
      event.Veto()
    
        
class Page_Location(wx.wizard.WizardPageSimple):

  lat=None
  lon=None

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    #definitions

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step5: Specify sensor locations')

    self.box_loc= wx.StaticBox(self, wx.ID_ANY, label="Measurement Location")
    self.bsz_loc = wx.StaticBoxSizer(self.box_loc,wx.HORIZONTAL)

    if have_mpl:
      self.fig_map = mpl.figure.Figure(figsize=(4.8,3.6),dpi=75)
      self.axs_map=self.fig_map.add_subplot(111)
      self.fig_map.subplots_adjust(left=0.0, right=1.0, top=1.0, bottom=0.0)
      self.can_map = FigureCanvas(self, -1, self.fig_map)
  
      self.sizer_nav = wx.BoxSizer(wx.VERTICAL)
      self.sizer_nav_zoom = wx.BoxSizer(wx.HORIZONTAL)
      self.label_nav_zoom = wx.StaticText(self, wx.ID_ANY, 'Zoom')
      self.spin_nav_zoom = wx.SpinButton( self, wx.ID_ANY,
                                         style=wx.SP_HORIZONTAL|wx.SP_ARROW_KEYS)
      self.delta_step=[90,20,10,5,2,1,0.5,0.2,0.1,0.05,0.02,0.01]
      self.detail_step=['c','c','c','l','l','l','i','i','i','h','h','h']
      self.spin_nav_zoom.SetMin(0)
      self.spin_nav_zoom.SetMax(len(self.delta_step)-1)
      self.spin_nav_zoom.SetValue(4)
      self.label_nav_move = wx.StaticText(self, wx.ID_ANY, 'Center')
      self.btn_nav_move_u = wx.Button(self, wx.ID_ANY, label=' Up  ')
      self.sizer_nav_move = wx.BoxSizer(wx.HORIZONTAL)
      self.btn_nav_move_l = wx.Button(self, wx.ID_ANY, label='Left ',
                                      style=wx.BU_EXACTFIT)
      self.btn_nav_move_r = wx.Button(self, wx.ID_ANY, label='Right',
                                      style=wx.BU_EXACTFIT)
      self.btn_nav_move_d = wx.Button(self, wx.ID_ANY, label='Down ')
    
    
    self.sizer_latlon = wx.FlexGridSizer(3,5,15,5)
    self.label_latlon = wx.StaticText(self, wx.ID_ANY, 'Postion')
    self.label_latlon_float = wx.StaticText(self, wx.ID_ANY, 'in degrees /w decimals')
    self.label_lat_float = wx.StaticText(self, wx.ID_ANY, 'Lat:')
    self.label_lon_float = wx.StaticText(self, wx.ID_ANY, 'Lon:')
    self.txt_lat_float=wx.TextCtrl(self, value='-000.0000',
                                 style=wx.TE_PROCESS_ENTER,
                                 size=(100,-1))
    self.txt_lon_float=wx.TextCtrl(self, value='-000.0000',
                                 style=wx.TE_PROCESS_ENTER,
                                 size=(100,-1))
    self.label_latlon_dms = wx.StaticText(self, wx.ID_ANY, 'in degrees, minutes, and seconds')
    self.label_lat_dms = wx.StaticText(self, wx.ID_ANY, 'Lat:')
    self.label_lon_dms = wx.StaticText(self, wx.ID_ANY, 'Lon:')
    self.txt_lat_dms=wx.TextCtrl(self, value='-000°00\'00\'\'',
                                 style=wx.TE_PROCESS_ENTER,
                                 size=(120,-1))
    self.txt_lon_dms=wx.TextCtrl(self, value='-000°00\'00\'\'',
                                 style=wx.TE_PROCESS_ENTER,
                                 size=(120,-1))


    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, 0, wx.ALIGN_CENTRE|wx.ALL, 5)
    if have_mpl:
      self.right_sizer.Add(self.bsz_loc,0 , wx.EXPAND|wx.ALL, 5)
      self.bsz_loc.Add(self.can_map, 0, wx.EXPAND|wx.ALL, 5)
      self.bsz_loc.Add(self.sizer_nav,0 , wx.EXPAND|wx.ALL, 5)
      self.sizer_nav.Add(self.sizer_nav_zoom)
      self.sizer_nav_zoom.Add(self.label_nav_zoom,0,wx.EXPAND|wx.ALL,5)
      self.sizer_nav_zoom.Add(self.spin_nav_zoom,0,wx.EXPAND|wx.ALL,5)
      self.sizer_nav.AddSpacer((-1,25))

      self.sizer_nav.AddSpacer(self.label_nav_move,0,wx.EXPAND|wx.ALL,5)
      self.sizer_nav.AddSpacer((-1,10))
      self.sizer_nav.Add(self.btn_nav_move_u,0,wx.CENTER|wx.ALL,5)
      self.sizer_nav.Add(self.sizer_nav_move,0,wx.EXPAND|wx.ALL,5)
      self.sizer_nav_move.Add(self.btn_nav_move_l,0,wx.CENTER|wx.ALL,5)
      self.sizer_nav_move.Add(self.btn_nav_move_r,0,wx.CENTER|wx.ALL,5)
      self.sizer_nav.Add(self.btn_nav_move_d,0,wx.CENTER|wx.ALL,5)

    self.right_sizer.Add(self.sizer_latlon,0 , wx.EXPAND|wx.ALL, 5)
    self.sizer_latlon.Add(self.label_latlon)
    self.sizer_latlon.Add((0,0))
    self.sizer_latlon.Add(self.label_latlon_float)
    self.sizer_latlon.Add((0,0))
    self.sizer_latlon.Add(self.label_latlon_dms)
    self.sizer_latlon.Add((0,0))
    self.sizer_latlon.Add(self.label_lat_float,0,wx.RIGHT|wx.ALL)
    self.sizer_latlon.Add(self.txt_lat_float)
    self.sizer_latlon.Add(self.label_lat_dms,0,wx.RIGHT|wx.ALL)
    self.sizer_latlon.Add(self.txt_lat_dms)
    self.sizer_latlon.Add((0,0))
    self.sizer_latlon.Add(self.label_lon_float,0,wx.RIGHT|wx.ALL)
    self.sizer_latlon.Add(self.txt_lon_float)
    self.sizer_latlon.Add(self.label_lon_dms,0,wx.RIGHT|wx.ALL)
    self.sizer_latlon.Add(self.txt_lon_dms)
    

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    if have_mpl:
      self.Bind(wx.EVT_SPIN, self.OnZoom, self.spin_nav_zoom)
      self.Bind(wx.EVT_BUTTON, self.OnMoveU, self.btn_nav_move_u)
      self.Bind(wx.EVT_BUTTON, self.OnMoveL, self.btn_nav_move_l)
      self.Bind(wx.EVT_BUTTON, self.OnMoveR, self.btn_nav_move_r)
      self.Bind(wx.EVT_BUTTON, self.OnMoveD, self.btn_nav_move_d)
    self.Bind(wx.EVT_TEXT_ENTER, self.OnTextdeg, self.txt_lat_float)
    self.Bind(wx.EVT_TEXT_ENTER, self.OnTextdeg, self.txt_lon_float)
    self.Bind(wx.EVT_TEXT_ENTER, self.OnTextdms, self.txt_lat_dms)
    self.Bind(wx.EVT_TEXT_ENTER, self.OnTextdms, self.txt_lon_dms)

    # fill in initially
    try:
      lat,lon=self.wizard.guilist['InstLatLon'].split(',')
    except:
      lat,lon=('0','0')
    self.lat=float(lat)
    self.lon=float(lon)
    self.Update()

  if have_mpl:
    def draw_map(self):
      sandclock = wx.BusyCursor()
      zoom = self.spin_nav_zoom.GetValue()
      delta = self.delta_step[zoom]
      detail= self.detail_step[zoom]
      self.axs_map.clear()
      self.map = Basemap(projection='merc',
                         llcrnrlat=self.lat-delta,
                         urcrnrlat=self.lat+delta,
                         llcrnrlon=self.lon-2*delta,
                         urcrnrlon=self.lon+2*delta,
                         lat_ts=20,resolution=detail,
                         ax=self.axs_map)
      # draw coastlines, country boundaries, fill continents.
      self.map.drawcoastlines(linewidth=0.25)
      self.map.drawcountries(linewidth=0.25)
      self.map.fillcontinents(color='coral',lake_color='aqua')
      # draw the edge of the map projection region (the projection limb)
      self.map.drawmapboundary(fill_color='aqua')
      self.map.drawrivers(linewidth=0.25,color='blue')
      # draw lat/lon grid lines every 30 degrees.
      self.map.drawmeridians(np.arange(self.lon-2*delta,
                                       self.lon+2*delta,
                                       delta))
      self.map.drawparallels(np.arange(self.lat-delta,
                                       self.lat+delta,
                                       0.5*delta))
      self.can_map.draw()
      del sandclock

    def OnZoom(self,event):
      zoom=self.spin_nav_zoom.GetValue()
      self.spin_nav_zoom.Disable()
      logging.debug('request zoom level %i'%zoom)
      self.draw_map()
      self.spin_nav_zoom.Enable()
      
    def OnMoveU(self,event):
      logging.debug('move center up')
      self.Update(move=(0,0.5))
    def OnMoveL(self,event):
      logging.debug('move center left')
      self.Update(move=(-1,0))
    def OnMoveR(self,event):
      logging.debug('move center right')
      self.Update(move=( 1,0))
    def OnMoveD(self,event):
      logging.debug('move center down')
      self.Update(move=(0,-0.5))
    
  def OnTextdeg(self,event):
    err=False
    try:
      self.lat=float(self.txt_lat_float.GetValue())
    except:
      self.txt_lat_float.SetBackgroundColour(wx.RED)
      err=True
    try:
      self.lon=float(self.txt_lon_float.GetValue())
    except:
      self.txt_lon_float.SetBackgroundColour(wx.RED)
      err=True
    if err:
      event.Skip()
    else:
      pass
      self.Update()

  def OnTextdms(self,event):
    err=False
    try:
      d,m,s=[ x for x in re.split('[°\']',self.txt_lat_dms.GetValue()) if x ]
      self.lat=dms2deg(d,m,s)
    except:
      self.txt_lat_dms.SetBackgroundColour(wx.RED)
      err=True
    try:
      d,m,s=[ x for x in re.split('[°\']',self.txt_lon_dms.GetValue()) if x ]
      self.lon=dms2deg(d,m,s)
    except:
      self.txt_lon_dms.SetBackgroundColour(wx.RED)
      err=True
    if err:
      event.Skip()
    else:
      self.Update()
      
  def Enter(self, event):
    pass

  def Update(self,event=0,move=(0,0)):
    color=wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW)
    if have_mpl:
      zoom = self.spin_nav_zoom.GetValue()
      self.lat += move[1]*self.delta_step[zoom]
      self.lon += move[0]*self.delta_step[zoom]
      self.draw_map()
    self.txt_lat_float.ChangeValue('%10.5f'%self.lat)
    self.txt_lon_float.ChangeValue('%10.5f'%self.lon)
    self.txt_lat_float.SetBackgroundColour(color)
    self.txt_lon_float.SetBackgroundColour(color)
    self.txt_lat_dms.ChangeValue(u'%4i°%02i\'%5.2f\'\''%deg2dms(self.lat))
    self.txt_lon_dms.ChangeValue(u'%4i°%02i\'%5.2f\'\''%deg2dms(self.lon))
    self.txt_lat_dms.SetBackgroundColour(color)
    self.txt_lon_dms.SetBackgroundColour(color)
 
  def Leave(self, event):
    latlon=','.join((self.txt_lat_float.GetValue(),
                                   self.txt_lon_float.GetValue()))
    logging.debug('stored InstLatLon %s'%latlon)                               
    self.wizard.guilist['InstLatLon']=latlon
        
#----------------------------------------------------------------------
class Page_Apparatus(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    #definitions
    lbl=['X:','Y:','Z:']
    ApImage={'Not present':'not-present.png'
           ,'CSATSonic':'CSATSonic.png'
           ,'TCouple':'TCouple.png'
           ,'CampKrypton':'CampKrypton.png'
           ,'Pt100':'Open-Wire.png'
           ,'Psychro':'missing.png'
           ,'Son3Dcal':'MetekUSA1.png'
           ,'MierijLyma':'missing.png'
           ,'LiCor7500':'LiCor7500.png'
           ,'KaijoTR90':'KaijoTR90.png'
           ,'KaijoTR61':'KaijoTR61.png'
           ,'GillSolent':'GillSolent.png'
           ,'GenericSonic':'MetekUSA1.png'
           }
    self.aparatus_bmp={x:wx.Bitmap(os.path.join(imagepath,ApImage[x]),wx.BITMAP_TYPE_PNG) for x in ApCodes }

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.select_sizer = wx.BoxSizer(wx.HORIZONTAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step6: Select devices')
    
    self.box_sonic = wx.StaticBox(self, wx.ID_ANY,label="Anemometer")
    self.bsz_sonic = wx.StaticBoxSizer(self.box_sonic,wx.VERTICAL)
    lst_sonic=['Not present']+[ x for x in ApCodes if ApType[x] == 'Sonic' ]
    self.cho_sonic = wx.Choice(self, wx.ID_ANY,choices=lst_sonic)
    self.bmp_sonic = wx.StaticBitmap(self, wx.ID_ANY, self.aparatus_bmp['Not present'],)
    self.txt_sonic_manu = wx.StaticText(self, wx.ID_ANY, 'Manufacturer:')
    self.txt_sonic_make = wx.StaticText(self, wx.ID_ANY, 'Model:')
    self.txt_sonic_path = wx.StaticText(self, wx.ID_ANY, 'Path length (m):')
    self.txc_sonic_manu = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_sonic_make = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_sonic_path = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txt_sonic_pos = wx.StaticText(self, wx.ID_ANY, 'Position (m):')
    self.szr_sonic_pos = [wx.BoxSizer(wx.HORIZONTAL) for i in range(3) ]
    self.lbl_sonic_pos = [wx.StaticText(self, wx.ID_ANY, lbl[i]) for i in range(3) ]
    self.txc_sonic_pos = [wx.TextCtrl(self, wx.ID_ANY, '') for i in range(3)]
  
    self.box_thermo = wx.StaticBox(self, wx.ID_ANY,label="Thermometer")
    self.bsz_thermo = wx.StaticBoxSizer(self.box_thermo,wx.VERTICAL)
    lst_thermo=['Not present']+[ x for x in ApCodes if ApType[x] == 'Thermo' ]
    self.cho_thermo = wx.Choice(self, wx.ID_ANY, choices=lst_thermo)
    self.bmp_thermo = wx.StaticBitmap(self, wx.ID_ANY, self.aparatus_bmp['Not present'])
    self.txt_thermo_manu = wx.StaticText(self, wx.ID_ANY, 'Manufacturer:')
    self.txt_thermo_make = wx.StaticText(self, wx.ID_ANY, 'Model:')
    self.txt_thermo_path = wx.StaticText(self, wx.ID_ANY, '')
    self.txc_thermo_manu = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_thermo_make = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_thermo_path = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txt_thermo_pos = wx.StaticText(self, wx.ID_ANY, 'Position (m):')
    self.szr_thermo_pos = [wx.BoxSizer(wx.HORIZONTAL) for i in range(3) ]
    self.lbl_thermo_pos = [wx.StaticText(self, wx.ID_ANY, lbl[i]) for i in range(3) ]
    self.txc_thermo_pos = [wx.TextCtrl(self, wx.ID_ANY, '') for i in range(3)]

    self.box_hygro = wx.StaticBox(self, wx.ID_ANY,label="Gas analyzer")
    self.bsz_hygro = wx.StaticBoxSizer(self.box_hygro,wx.VERTICAL)
    lst_hygro=['Not present']+[ x for x in ApCodes if ApType[x] == 'Hygro' ]
    self.cho_hygro = wx.Choice(self, wx.ID_ANY, choices=lst_hygro)
    self.bmp_hygro = wx.StaticBitmap(self, wx.ID_ANY, self.aparatus_bmp['Not present'])
    self.txt_hygro_manu = wx.StaticText(self, wx.ID_ANY, 'Manufacturer:')
    self.txt_hygro_make = wx.StaticText(self, wx.ID_ANY, 'Model:')
    self.txt_hygro_path = wx.StaticText(self, wx.ID_ANY, 'Path length (m):')
    self.txc_hygro_manu = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_hygro_make = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txc_hygro_path = wx.TextCtrl(self, wx.ID_ANY, '')
    self.txt_hygro_pos = wx.StaticText(self, wx.ID_ANY, 'Position (m):')
    self.szr_hygro_pos = [wx.BoxSizer(wx.HORIZONTAL) for i in range(3) ]
    self.lbl_hygro_pos = [wx.StaticText(self, wx.ID_ANY, lbl[i]) for i in range(3) ]
    self.txc_hygro_pos = [wx.TextCtrl(self, wx.ID_ANY, '') for i in range(3)]
    
    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, flag=wx.ALIGN_CENTRE|wx.ALL, border=5)
    self.right_sizer.Add(self.select_sizer, flag=wx.EXPAND)

    self.select_sizer.AddSpacer((15,-1))
    self.select_sizer.Add(self.bsz_sonic, flag=wx.EXPAND)
    self.bsz_sonic.Add(self.cho_sonic, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_sonic.Add(self.bmp_sonic, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_sonic.Add(self.txt_sonic_manu, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txc_sonic_manu, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txt_sonic_make, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txc_sonic_make, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txt_sonic_path, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txc_sonic_path, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_sonic.Add(self.txt_sonic_pos, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    for i in range(3):
      self.bsz_sonic.Add(self.szr_sonic_pos[i], 0, wx.EXPAND|wx.ALL, 5)
      self.szr_sonic_pos[i].Add(self.lbl_sonic_pos[i])
      self.szr_sonic_pos[i].Add(self.txc_sonic_pos[i], flag=wx.EXPAND)
    
    self.select_sizer.AddSpacer((15,-1))
    self.select_sizer.Add(self.bsz_thermo, flag=wx.EXPAND)
    self.bsz_thermo.Add(self.cho_thermo, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_thermo.Add(self.bmp_thermo, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_thermo.Add(self.txt_thermo_manu, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txc_thermo_manu, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txt_thermo_make, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txc_thermo_make, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txt_thermo_path, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txc_thermo_path, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_thermo.Add(self.txt_thermo_pos, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    for i in range(3):
      self.bsz_thermo.Add(self.szr_thermo_pos[i], 0, wx.EXPAND|wx.ALL, 5)
      self.szr_thermo_pos[i].Add(self.lbl_thermo_pos[i])
      self.szr_thermo_pos[i].Add(self.txc_thermo_pos[i], flag=wx.EXPAND)

    self.select_sizer.AddSpacer((15,-1))
    self.select_sizer.Add(self.bsz_hygro, flag=wx.EXPAND)
    self.bsz_hygro.Add(self.cho_hygro, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_hygro.Add(self.bmp_hygro, 0, wx.EXPAND|wx.ALL, 5)
    self.bsz_hygro.Add(self.txt_hygro_manu, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txc_hygro_manu, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txt_hygro_make, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txc_hygro_make, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txt_hygro_path, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txc_hygro_path, 0, wx.EXPAND|wx.LEFT|wx.RIGHT, 5)
    self.bsz_hygro.Add(self.txt_hygro_pos, 0, wx.EXPAND|wx.TOP|wx.LEFT|wx.RIGHT, 5)
    for i in range(3):
      self.bsz_hygro.Add(self.szr_hygro_pos[i], 0, wx.EXPAND|wx.ALL, 5)
      self.szr_hygro_pos[i].Add(self.lbl_hygro_pos[i])
      self.szr_hygro_pos[i].Add(self.txc_hygro_pos[i], flag=wx.EXPAND)

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    self.Bind(wx.EVT_CHOICE, self.OnSelection, self.cho_sonic)
    self.Bind(wx.EVT_CHOICE, self.OnSelection, self.cho_thermo)
    self.Bind(wx.EVT_CHOICE, self.OnSelection, self.cho_hygro)
    for i in range(3):
      self.Bind(wx.EVT_TEXT, self.OnEdit, self.txc_sonic_pos[i])
      self.Bind(wx.EVT_TEXT, self.OnEdit, self.txc_thermo_pos[i])
      self.Bind(wx.EVT_TEXT, self.OnEdit, self.txc_hygro_pos[i])
    
    # fill in initially

  def get_settings(self):
    try:
      i=int(self.wizard.guilist['SonCal.QQType'])
    except:
      i=0
    self.code_sonic=ApCodes[i]
    logging.debug('SonCal.QQType = %i -> code_sonic = %s'%(i,self.code_sonic))
    try:
      i=int(self.wizard.guilist['CoupCal.QQType'])
    except:
      i=0
    self.code_thermo=ApCodes[i]
    logging.debug('CoupCal.QQType = %i -> code_thermo = %s'%(i,self.code_thermo))
    try:
      i=int(self.wizard.guilist['HygCal.QQType'])
    except:
      i=0
    self.code_hygro=ApCodes[i]
    logging.debug('HygCal.QQType = %i -> code_hygro = %s'%(i,self.code_hygro))
    #Co2Cal.QQType ignored since all known devices are dual-use
    try:
      v=int(self.wizard.guilist['SonCal.QQYaw'])
    except:
      v=0.
    self.yaw_sonic=v
    logging.debug('SonCal.QQYaw = %f -> code_hygro = %f'%(v,self.yaw_sonic))
    axname=['QQX','QQY','QQZ']
    self.pos_sonic=[0,0,0]
    for i in range(3):
      key='SonCal.'+axname[i]
      try:
        v=float(self.wizard.guilist[key])
      except:
        v=0.
      self.pos_sonic[i]=str(v)
      logging.debug('%s -> pos_sonic[%i] = %f'%(key,i,v))
    self.pos_thermo=[0,0,0]
    for i in range(3):
      key='CoupCal.'+axname[i]
      try:
        v=float(self.wizard.guilist[key])
      except:
        v=0.
      self.pos_thermo[i]=str(v)
      logging.debug('%s -> pos_thermo[%i] = %f'%(key,i,v))
    self.pos_hygro=[0,0,0]
    for i in range(3):
      key='HygCal.'+axname[i]
      try:
        v=float(self.wizard.guilist[key])
      except:
        v=0.
      self.pos_hygro[i]=str(v)
      logging.debug('%s -> pos_hygro[%i] = %f'%(key,i,v))
      

  def store_settings(self):
    axname=['QQX','QQY','QQZ']
    self.wizard.guilist['SonCal.QQType']=str(ApCodes.index(self.code_sonic))
    self.wizard.guilist['CoupCal.QQType']=str(ApCodes.index(self.code_thermo))
    self.wizard.guilist['HygCal.QQType']=str(ApCodes.index(self.code_hygro))
    self.wizard.guilist['Co2Cal.QQType']=str(ApCodes.index(self.code_hygro))
    for k in ['Son','Coup','Hyg','Co2']:
      logging.debug('stored '+k+'Cal.QQType %s'%self.wizard.guilist[k+'Cal.QQType'])
      

    self.wizard.guilist['SonCal.QQPitch']=str(0.0) # only used if fixed angles are selected
    self.wizard.guilist['SonCal.QQRoll']=str(0.0)  # only used if fixed angles are selected
    self.wizard.guilist['SonCal.QQYaw']=str(self.yaw_sonic)
    for k in ['Pitch','Roll','Yaw']:
      logging.debug('stored SonCal.QQ'+k+' %s'%self.wizard.guilist['SonCal.QQ'+k])


    self.wizard.guilist['SonCal.QQPath']=str(ApPath[self.code_sonic])
    # Coup.QQPath is not used
    self.wizard.guilist['HygCal.QQPath']=str(ApPath[self.code_hygro])
    self.wizard.guilist['Co2Cal.QQPath']=str(ApPath[self.code_hygro])
    for k in ['Son','Hyg','Co2']:
      logging.debug('stored '+k+'Cal.QQPath %s'%self.wizard.guilist[k+'Cal.QQPath'])

    for i in range(3):
      self.wizard.guilist['SonCal.'+axname[i]]=str(float(self.pos_sonic[i]))
      self.wizard.guilist['CoupCal.'+axname[i]]=str(float(self.pos_thermo[i]))
      self.wizard.guilist['HygCal.'+axname[i]]=str(float(self.pos_hygro[i]))
      self.wizard.guilist['Co2Cal.'+axname[i]]=str(float(self.pos_hygro[i]))
      for k in ['Son','Coup','Hyg','Co2']:
        logging.debug('stored '+k+'Cal.'+axname[i]+' %s'%self.wizard.guilist[k+'Cal.'+axname[i]])
    
  def Update(self):
    self.cho_sonic.SetStringSelection(self.code_sonic)    
    self.cho_thermo.SetStringSelection(self.code_thermo)    
    self.cho_hygro.SetStringSelection(self.code_hygro)    

    self.bmp_sonic.SetBitmap(self.aparatus_bmp[self.code_sonic])    
    self.bmp_thermo.SetBitmap(self.aparatus_bmp[self.code_thermo])    
    self.bmp_hygro.SetBitmap(self.aparatus_bmp[self.code_hygro])    

    self.txc_sonic_manu.SetValue(ApCompany[self.code_sonic])    
    self.txc_thermo_manu.SetValue(ApCompany[self.code_thermo])    
    self.txc_hygro_manu.SetValue(ApCompany[self.code_hygro])    
    
    self.txc_sonic_make.SetValue(ApMake[self.code_sonic])    
    self.txc_thermo_make.SetValue(ApMake[self.code_thermo])    
    self.txc_hygro_make.SetValue(ApMake[self.code_hygro])    

    self.txc_sonic_path.SetValue(str(ApPath[self.code_sonic]))
    if self.code_sonic in ['Son3Dcal', 'GenericSonic']:
      self.txc_sonic_path.SetEditable(True)
    else:
      self.txc_sonic_path.SetEditable(False)
    #self.txc_thermo_path is only placeholder
    self.txc_hygro_path.SetValue(str(ApPath[self.code_hygro]))
    if self.code_hygro in ['MierijLyma']:
      self.txc_hygro_path.SetEditable(True)
    else:
      self.txc_hygro_path.SetEditable(False)

    for i in range(3):
      self.txc_sonic_pos[i].ChangeValue(self.pos_sonic[i])
      self.txc_thermo_pos[i].ChangeValue(self.pos_thermo[i])
      self.txc_hygro_pos[i].ChangeValue(self.pos_hygro[i])
          
  def Enter(self, event):
    self.get_settings()
    self.Update()

  def OnSelection(self, event):
    self.code_sonic=self.cho_sonic.GetStringSelection()
    self.code_thermo=self.cho_thermo.GetStringSelection()
    self.code_hygro=self.cho_hygro.GetStringSelection()
    self.Update()
    
  def OnEdit(self, event):
    for i in range(3):
      logging.debug(self.txc_sonic_pos[i].GetValue())
      self.pos_sonic[i]=self.txc_sonic_pos[i].GetValue()
      try:
        qq=float(self.pos_sonic[i])
      except:
        self.txc_sonic_pos[i].SetBackgroundColour(wx.RED)
      else:
        self.txc_sonic_pos[i].SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
      self.pos_thermo[i]=self.txc_thermo_pos[i].GetValue()
      try:
        qq=float(self.pos_thermo[i])
      except:
        self.txc_thermo_pos[i].SetBackgroundColour(wx.RED)
      else:
        self.txc_thermo_pos[i].SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
      self.pos_hygro[i]=self.txc_hygro_pos[i].GetValue()
      try:
        qq=float(self.pos_hygro[i])
      except:
        self.txc_hygro_pos[i].SetBackgroundColour(wx.RED)
      else:
        self.txc_hygro_pos[i].SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
    
  def Leave(self, event):
    self.store_settings()


#----------------------------------------------------------------------
class Page_Intervals(wx.wizard.WizardPageSimple):

  interval_avg=None
  interval_plfit=None
  unit_avg=None
  unit_plfit=None

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step7: Select intervals')
    
    self.box_averaging = wx.StaticBox(self, wx.ID_ANY,label="Averaging interval")
    self.bsz_averaging = wx.StaticBoxSizer(self.box_averaging,wx.HORIZONTAL)
    self.txt_averaging = wx.StaticText(self, wx.ID_ANY, 'Duration:')
    self.txc_averaging = wx.TextCtrl(self, wx.ID_ANY, '', 
                                     size=(100,-1),
                                     style=wx.TE_PROCESS_ENTER)
    self.cbx_averaging = wx.ComboBox(self, wx.ID_ANY, 
                                     choices=['s','m','h','d','w'],
                                     style=wx.CB_DROPDOWN|wx.CB_READONLY)

    self.box_planarfit = wx.StaticBox(self, wx.ID_ANY,label="Planar-fit interval")
    self.bsz_planarfit = wx.StaticBoxSizer(self.box_planarfit,wx.HORIZONTAL)
    self.txt_planarfit = wx.StaticText(self, wx.ID_ANY, 'Duration:')
    self.txc_planarfit = wx.TextCtrl(self, wx.ID_ANY, '', 
                                     size=(100,-1),
                                     style=wx.TE_PROCESS_ENTER)
    self.cbx_planarfit = wx.ComboBox(self, wx.ID_ANY, 
                                     choices=['s','m','h','d','w'],
                                     style=wx.CB_DROPDOWN|wx.CB_READONLY)

    
    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, flag=wx.ALIGN_CENTRE|wx.ALL, border=10)
    
    self.right_sizer.Add(self.bsz_averaging, flag=wx.EXPAND|wx.ALL, border=5)
    self.bsz_averaging.Add(self.txt_averaging, flag=wx.EXPAND|wx.ALL, border=10)
    self.bsz_averaging.AddSpacer((10,-1))
    self.bsz_averaging.Add(self.txc_averaging, flag=wx.EXPAND|wx.ALL, border=10)
    self.bsz_averaging.Add(self.cbx_averaging, 
                           flag=wx.EXPAND|wx.TOP|wx.RIGHT|wx.BOTTOM, border=10)

    self.right_sizer.Add(self.bsz_planarfit, flag=wx.EXPAND|wx.ALL, border=5)
    self.bsz_planarfit.Add(self.txt_planarfit, flag=wx.EXPAND|wx.ALL, border=10)
    self.bsz_planarfit.AddSpacer((10,-1))
    self.bsz_planarfit.Add(self.txc_planarfit, flag=wx.EXPAND|wx.ALL, border=10)
    self.bsz_planarfit.Add(self.cbx_planarfit, 
                           flag=wx.EXPAND|wx.TOP|wx.RIGHT|wx.BOTTOM, border=10)

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    self.Bind(wx.EVT_TEXT, self.OnEdit, self.txc_averaging)
    self.Bind(wx.EVT_TEXT, self.OnEdit, self.txc_planarfit)
    self.Bind(wx.EVT_COMBOBOX, self.OnUnit, self.cbx_averaging)
    self.Bind(wx.EVT_COMBOBOX, self.OnUnit, self.cbx_planarfit)
    
    
    # fill in initially

  def get_settings(self):
    # get value 
    try:
      i=int(float(self.wizard.guilist['AvgInterval']))
    except:
      i=0
    self.interval_avg=i
    logging.debug('AvgInterval = %i s'%self.interval_avg)
    # convert longer intervals to longer units
    if self.interval_avg%3600 ==0:
      self.unit_avg='h'
      self.interval_avg=self.interval_avg/3600
    elif  self.interval_avg%60 ==0:
      self.unit_avg='m'
      self.interval_avg=self.interval_avg/60
    else:
      self.unit_avg='s'
    
    try:
      i=int(float(self.wizard.guilist['PlfitInterval']))
    except:
      i=0
    # convert days to seconds
    self.interval_plfit=i*86400
    logging.debug('PlfitInterval = %i s'%self.interval_plfit)
    # convert longer intervals to longer units
    if self.interval_plfit%(7*86400) ==0:
      self.unit_plfit='w'
      self.interval_plfit=self.interval_plfit/(7*86400)
    elif self.interval_plfit%86400 ==0:
      self.unit_plfit='d'
      self.interval_plfit=self.interval_plfit/86400
    elif self.interval_plfit%3600 ==0:
      self.unit_plfit='h'
      self.interval_plfit=self.interval_plfit/3600
    elif  self.interval_plfit%60 ==0:
      self.unit_plfit='m'
      self.interval_plfit=self.interval_plfit/60
    else:
      self.unit_plfit='s'
      

  def store_settings(self):
    self.cbx_averaging.SetValue('s')  
    self.cbx_planarfit.SetValue('d')  
    self.OnUnit(0)

    self.wizard.guilist['AvgInterval']=str(int(float(self.txc_averaging.GetValue())))
    logging.debug('stored AvgInterval %s s'%self.wizard.guilist['AvgInterval'])
    
    self.wizard.guilist['PlfitInterval']=str(float(self.txc_planarfit.GetValue()))
    logging.debug('stored PlfitInterval %s d'%self.wizard.guilist['PlfitInterval'])
    
  def Update(self):
    self.txc_averaging.ChangeValue(str(self.interval_avg))
    self.cbx_averaging.SetValue(self.unit_avg)
    self.txc_planarfit.ChangeValue(str(self.interval_plfit))
    self.cbx_planarfit.SetValue(self.unit_plfit)

  def Enter(self, event):
    self.get_settings()
    self.Update()
    
  def OnEdit(self, event):
    try:
      self.interval_avg=int(self.txc_averaging.GetValue())
      if self.interval_avg <= 0: raise ValueError
    except:
      self.txc_averaging.SetBackgroundColour(wx.RED)
    else:
      self.txc_averaging.SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
    self.unit_avg=self.cbx_averaging.GetValue()

    try:
      self.interval_plfit=float(self.txc_planarfit.GetValue())
      if self.interval_plfit <= 0: raise ValueError
    except:
      self.txc_planarfit.SetBackgroundColour(wx.RED)
    else:
      self.txc_planarfit.SetBackgroundColour(wx.SystemSettings.GetColour(wx.SYS_COLOUR_WINDOW))
    self.unit_plfit=self.cbx_planarfit.GetValue()
    
    
  def OnUnit(self, event):
    mult={'s':1,
          'm':60,
          'h':3600,
          'd':86400,
          'w':604800}

    # averaging      
    mult_avg_old=mult[self.unit_avg]
    unit_avg_new=self.cbx_averaging.GetValue()
    mult_avg_new=mult[unit_avg_new]
    interval_avg_new=self.interval_avg*mult_avg_old/mult_avg_new
    if interval_avg_new > 0.1 : 
      self.interval_avg=interval_avg_new
      self.unit_avg=unit_avg_new
      
    # planar fit
    mult_plfit_old=mult[self.unit_plfit]
    unit_plfit_new=self.cbx_planarfit.GetValue()
    mult_plfit_new=mult[unit_plfit_new]
    interval_plfit_new=self.interval_plfit*mult_plfit_old/mult_plfit_new
    if interval_plfit_new > 0.1 : 
      self.interval_plfit=interval_plfit_new
      self.unit_plfit=unit_plfit_new
    # 
    self.Update()

  def Leave(self, event):
    ok=True
    if ok:
      self.store_settings()
    else:
      event.Veto()

#----------------------------------------------------------------------
class Page_Confirm(wx.wizard.WizardPageSimple):

  #----------------------------------------------------------------------
  def __init__(self, parent):
    # call generic constructor
    wx.wizard.WizardPageSimple.__init__(self, parent)
    self.wizard=parent    

    # define the elements
    self.right_sizer = wx.BoxSizer(wx.VERTICAL)
    self.title = wx.StaticText(self, wx.ID_ANY, 'Step8: Confirm')
    
    self.box_ready = wx.StaticBox(self, wx.ID_ANY,label="Ready to go")
    self.bsz_ready = wx.StaticBoxSizer(self.box_ready,wx.HORIZONTAL)
    self.txt_ready = wx.StaticText(self, wx.ID_ANY
    ,''' 
    Select which action you want to take now.\n
    If you wish to refine configuration setting before running
    the actual processing, you should\n
    1) just save the created settings\n
    2) edit the settings file manually (plese refer to the manual)\n
    3) run this program again using the "run" subcommand\n
    Clicking "Finish" will immediately start the processing.
    ''')
    self.rbx_defs=wx.RadioBox(self, wx.ID_ANY, label='Select action',
                              choices=['exit saving configuration (only non-defeault settings)',
                                       'exit saving full configuration (all available settings)',
                                       'start processing now'],
                              style=wx.RA_VERTICAL)
    
    # assemble the page    
    self.SetSizer(self.right_sizer)

    self.right_sizer.Add(self.title, flag=wx.ALIGN_CENTRE|wx.ALL, border=10)
    
    self.right_sizer.Add(self.bsz_ready, flag=wx.EXPAND|wx.ALL, border=5)
    self.bsz_ready.Add(self.txt_ready, flag=wx.EXPAND|wx.ALL, border=10)

    self.right_sizer.AddSpacer((-1,10))
    self.right_sizer.Add(self.rbx_defs, 0, wx.EXPAND|wx.ALL, 5)
    self.right_sizer.AddSpacer((-1,10))

    # set design
    self.title.SetFont(Font_Title())
    
    # event bindings
    self.Bind(wx.EVT_RADIOBOX, self.Update, self.rbx_defs)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGED, self.Enter)
    self.Bind(wx.wizard.EVT_WIZARD_PAGE_CHANGING, self.Leave)
    
    
    # fill in initially


  def Enter(self, event):
    self.rbx_defs.SetSelection(0)
    
  def Update(self, event=0):
    n=self.rbx_defs.GetSelection()
    actions=['save','savefull','execute']
    if n in range(len(actions)):
      self.wizard.action=actions[n]
    else:
      raise ValueError('internal error (unknown action)')

  def Leave(self, event):
    self.Update()      

#----------------------------------------------------------------------
   
class Wizard(wx.wizard.Wizard):
  defaults=dict()
  gulist=dict()
  action=None
  def __init__(self, parent, id=wx.ID_ANY, title=wx.EmptyString, 
               bitmap=wx.NullBitmap, pos=wx.DefaultPosition, 
               style=wx.DEFAULT_DIALOG_STYLE, defs={}, pars={}):
    # original constructor
    wx.wizard.Wizard.__init__(self, parent, id, title, bitmap, pos, style)
    # custom additions
    self.defaults=defs
    self.guilist=pars
    # catch the events
    self.Bind(wx.wizard.EVT_WIZARD_CANCEL, self.on_cancel) 
  
  def on_cancel(self, evt):
    # Cancel button has been pressed
    logging.info('cancelled by user')
    quit()
  
def setup_wizard(defaults,guilist):
  app = wx.App(False)
  wizard = Wizard(None, -1, "EC-PeT Setup Wizard",
                  bitmap=wx.Bitmap(os.path.join(imagepath,'gui-image_text.png'),
                                   wx.BITMAP_TYPE_PNG),
                  defs=defaults,pars=guilist)
  page1 = Page_Welcome(wizard)
  page2 = Page_Dirs(wizard)
  page3 = Page_Files(wizard)
  page4 = Page_Columns(wizard)
  page5 = Page_Time(wizard)
  page6 = Page_Location(wizard)
  page7 = Page_Apparatus(wizard)
  page8 = Page_Intervals(wizard)
  page9 = Page_Confirm(wizard)
 
  wx.wizard.WizardPageSimple.Chain(page1, page2)
  wx.wizard.WizardPageSimple.Chain(page2, page3)
  wx.wizard.WizardPageSimple.Chain(page3, page4)
  wx.wizard.WizardPageSimple.Chain(page4, page5)
  wx.wizard.WizardPageSimple.Chain(page5, page6)
  wx.wizard.WizardPageSimple.Chain(page6, page7)
  wx.wizard.WizardPageSimple.Chain(page7, page8)
  wx.wizard.WizardPageSimple.Chain(page8, page9)
  wizard.FitToPage(page1)
 
  wizard.RunWizard(page1)
  
  guilist=wizard.guilist
  action=wizard.action
  logging.debug('setup_wizard: action = %s'%action)
  wizard.Destroy()
  app.MainLoop()
  app.Destroy()
  return (guilist,action)

class Run_Window(wx.Frame):
  def __init__(self, parent, id=-1, title=wx.EmptyString, 
                 pos=wx.DefaultPosition, size=(640,480),
                 style=wx.DEFAULT_FRAME_STYLE, name=wx.FrameNameStr):
    wx.Frame.__init__(self, parent, id, title, pos, size, style, name)
    self.sizer=wx.BoxSizer(wx.VERTICAL)      
    self.szr_buttons=wx.BoxSizer(wx.HORIZONTAL)      
    self.console = wx.TextCtrl(self,wx.ID_ANY,
                               style=wx.TE_MULTILINE | wx.TE_AUTO_SCROLL | wx.TE_RICH2,
                               size=(640,400))
    self.progress = wx.Gauge(self,wx.ID_ANY,
                             size=(640,20),
                             style=wx.GA_HORIZONTAL,
                             range=100)                           
    self.btn_abort = wx.Button(self,wx.ID_ANY,'Abort')
    self.btn_close = wx.Button(self,wx.ID_ANY,'Close')

    self.SetSizer(self.sizer)
    self.sizer.Add(self.console,0, wx.EXPAND|wx.ALL, 5)
    self.sizer.Add(self.progress,0, wx.EXPAND|wx.ALL, 5)
    self.sizer.Add(self.szr_buttons,0, wx.EXPAND|wx.ALL, 5)
    self.szr_buttons.AddSpacer( ( 0, 0), 1, wx.EXPAND, 0 )
    self.szr_buttons.Add(self.btn_abort)
    self.szr_buttons.Add(self.btn_close)
    
    self.Bind(wx.EVT_BUTTON, self.OnAbort, self.btn_abort)
    self.Bind(wx.EVT_BUTTON, self.OnClose, self.btn_close)
    
    self.btn_close.Disable()
    self.Layout()

  def OnClose(self,event):
    self.Destroy()
    
  def OnAbort(self,event):
    if 'proc' in globals():
      proc.kill()
    self.Destroy()
    quit()
    
  def write(self,text):
    self.console.AppendText(text)
    sys.__stdout__.write(text)
    wx.Yield()
  def flush(self):
    pass
      
def graphical_progs(conf,run_config):
  app = wx.App()
  app.window=Run_Window(None,wx.ID_ANY,title="EC-PeT running ...")
  app.window.Show()
  app.window.console.AppendText('starting ...')
  app.window.Show(True)
  app.window.Layout()
  wx.Yield()

## redirect logger
## http://stackoverflow.com/q/2819791

  sys.stdout.flush()
  sys.stdout=app.window

  run_progs(conf,run_config,app=app)

  app.window.btn_close.Enable()
  sys.stdout=sys.__stdout__
  app.MainLoop()
  app.Destroy()
# ----------------------------------------------------------------
#
def graphical_interface(defaults):
  #
  # List of variables that are set by the GUI
  #
  set_gui=[
  'ConfName',
  'AvgInterval',
  'PlfitInterval',
  'RawDir','DatDir','OutDir',
  'RawFastData','RawSlowData',
  'fastfmt.U_col',
  'fastfmt.V_col',
  'fastfmt.W_col',
  'fastfmt.Tsonic_col',
  'fastfmt.Tcouple_col',
  'fastfmt.Humidity_col',
  'fastfmt.CO2_col',
  'fastfmt.Press_col',
  'fastfmt.diag_col',
  'fastfmt.agc_col',
  'slowfmt.Tref_col',
  'slowfmt.RelHum_col',
  'slowfmt.Pref_col',
  'DateBegin','DateEnd',
  'Par.FREQ',
  'InstLatLon',
  'SourceArea',
  'SonCal.QQType',
  'SonCal.QQX',
  'SonCal.QQY',
  'SonCal.QQZ',
  'SonCal.QQYaw',
  'SonCal.QQPath',
  'CoupCal.QQType',
  'CoupCal.QQX',
  'CoupCal.QQY',
  'CoupCal.QQZ',
  'HygCal.QQType',
  'HygCal.QQX',
  'HygCal.QQY',
  'HygCal.QQZ',
  'HygCal.QQPath',
  'Co2Cal.QQType',
  'Co2Cal.QQX',
  'Co2Cal.QQY',
  'Co2Cal.QQZ',
  'Co2Cal.QQPath',
  ]
  guilist={ x : defaults[x] for x in set_gui }
  global gui_image
  gui_image=os.path.join(imagepath,'gui-image_text.png')
  arglist,action=setup_wizard(defaults,guilist)
#  arglist=guilist
  logging.debug('graphical_interface: action = %s'%action)
  return (arglist,action)  
    
# ----------------------------------------------------------------
#
# switch user interface
#
def user_interface():
  logging.debug('working directory: %s'%os.getcwd())
  defaults=read_conf_file(conf_default())
  # check number of command line arguments
  # 1 -> only command given
  if len(sys.argv) > 1 :
    # if command line arguments are present, get them
    arglist,command = command_line_parser(defaults)
    #
    logging.debug('selected command: %s'%command)
    # create a complete config with all the user settings
    if command == 'make':
      conf = conf_complete(defaults,arglist)
    elif command == 'update':
      oldconf = conf_complete(defaults,read_conf_file(arglist['ConfName']))
      conf = conf_apply(oldconf,arglist)
    elif command =='run':  
      conf = conf_complete(defaults,read_conf_file(arglist['ConfName']))
    else:
      raise ValueError('unknown command "%s"'%command)
    action='execute'
  else:
    # command line arguments are not present, call GUI
    if not (have_wx):
     # quit if no graphic environment is available
      logging.critical('text mode wizard not yet impemented')
      quit()
    else:
      global imagepath
      imagepath=find_imagepath()
    # execute the wizard
    arglist,action=graphical_interface(defaults)
    # logging.debug(str(arglist))
    command='visual'
    # create a complete config with all the user settings
    conf = conf_complete(defaults,arglist)
      
  # after getting user input:      
  #
  # write reduced form of the settings to user-specified location
  if command != 'run':
    if action in ['savefull']:
      conf_write(defaults,conf,full=True)
    elif action in ['save','execute']:
      conf_write(defaults,conf)
    else:
      raise ValueError('unknown action "%s"'%action)
    
  if action == 'execute':
    #
    # get a temporary filename
    f=tempfile.NamedTemporaryFile(suffix='.conf',delete=False)
    run_config=f.name
    f.close()
    #
    # expand glob patterns in config
    conf=conf_glob(conf)
    #
    # add missing times
    if ( conf['DateBegin'] is None or 
         unquote(conf['DateBegin']) is '' or
         conf['DateEnd'] is None or 
         unquote(conf['DateEnd']) is '' ):
      ff=conf['RawFastData'].split(' ')
      fs=conf['RawSlowData'].split(' ')
      tr=get_time_info(conf['RawDir'],ff+fs)
      if (conf['DateBegin'] is None or 
          unquote(conf['DateBegin']) is '' ):
        conf['DateBegin'] = tr[0].strftime('%Y-%m-%d %H:%M:%S')
      if (conf['DateEnd'] is None or 
          unquote(conf['DateEnd']) is '' ):
        conf['DateEnd']   = tr[1].strftime('%Y-%m-%d %H:%M:%S')

    # store full config in temp file
    conf_write(defaults,conf,ConfName=run_config,full=True )
    
    #
    # calculate planar-fit intervals
    plfit_interval(defaults,conf)
    
    if command == 'visual':
      graphical_progs(conf,run_config)
    else:
      run_progs(conf,run_config)
  
    #os.remove(run_config)
  
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
    user_interface()
