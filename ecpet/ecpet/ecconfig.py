# -*- coding: utf-8 -*-
"""
Created on Thu Feb 22 21:28:40 2018

@author: clemens
"""
import re
import os
import sys
import site
import logging

try:
  import pkg_resources
  __havepkg__ = True
except:
  __havepkg__ = False


from .__version__ import __title__
from . import ecfile
from .ecutils import uncomment,unquote,sub_dict


home= os.path.expanduser("~")
package_name=__title__
cwd=os.getcwd()

# ----------------------------------------------------------------
#
# read config file that contains no sections
# (http://stackoverflow.com/questions/2819696/parsing-properties-file-in-python/28563058#28563058)
#
def read_file(f):
  logging.debug('parsing config file %s'%f)
  with open(f,'r') as fid:
    content=fid.readlines()
  cd={}
  for line in content:
    l = uncomment(line.strip())
    if '=' in l:
      k,v=l.split('=',2)
      cd[k.strip()]=v.strip()
  #
  # why was this commented?
  #    
  for i in cd:
   cd[i]=unquote(cd[i])
  return cd

# ----------------------------------------------------------------
#
# write config file that contains no sections
#
def write_file(f,conf):
  logging.debug('writing config file %s'%f)
  # put quotes around non-numeric values
  cd=conf.copy()
  for i in cd:
    if cd[i] is None:
      cd[i]=""
#    try:
#      float(cd[i])
#    except:
#      cd[i]='"'+cd[i]+'"'
 # write all values
  with open(f,'w') as fid:
    for k,v in cd.items():
      fid.write('%s = %s\n'%(k,v))
  return True

# ----------------------------------------------------------------
#
# find GUI images
#
#
def find_imagepath():
  if __havepkg__:
      pp=[pkg_resources.resource_filename(__title__, 'images')]
  else:
      pp=[os.path.join(sys.prefix,'share',package_name,'images')]+[
          os.path.join(x,package_name,'images') for x in site.getsitepackages()]+[
          os.path.join(cwd,'images')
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
def default():
  if __havepkg__:
      dp=[pkg_resources.resource_filename(__title__, 'default.conf')]
  else:
      exedir=os.path.abspath(os.path.dirname(sys.argv[0]))
      dp=[os.path.join(home,'.'+package_name),
          os.path.join(sys.prefix,'share',package_name,'default.conf')]+[
          os.path.join(x,package_name,'default.conf') for x in site.getsitepackages()]+[
          os.path.join(exedir,'default.conf')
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


## ----------------------------------------------------------------
#
#  check some basic configuration errors
#
def check_basic(conf):
  #
  # read column numbers into dict
  col_f={}
  Obj_f=re.compile('fastfmt\.(.*)_col')
  for k, v in conf.iteritems():   # iter on both keys and values
    m=Obj_f.match(k)
    if m :
      col_f[m.group(1)]=int(float(v))
  col_s={}
  Obj_s=re.compile('slowfmt\.(.*)_col')
  for k, v in conf.iteritems():   # iter on both keys and values
    m=Obj_s.match(k)
    if m :
      col_s[m.group(1)]=int(float(v))
  #
  #


  if min(col_f['U'],col_f['V'],col_f['W']) <= 0:
    logging.error('less than three columns specified for wind')
    raise ValueError
  if col_f['CO2'] <= 0:
    logging.warning('no column specified for CO2')
  if col_f['Humidity'] <= 0:
    logging.warning('no column specified for H2O')
  if max(col_f['Tsonic'],col_f['Tcouple']) <= 0:
    logging.error('no columns specified for temperature')
    logging.debug('Tsonic={:d}; Tcouple={:d}'.format(+col_f['Tsonic'],col_f['Tcouple']))
    raise ValueError
  if col_f['diag'] <= 0:
    logging.warning('no column specified for Anemometer diganostics')
  if col_f['agc'] <= 0:
    logging.warning('no column specified for IRGA diganostics')
  if max(col_s['Pref'],col_f['Press']) <= 0:
    logging.error('no pressure column specified at all')
    logging.debug('Pref={:d}; Press={:d}'.format(+col_s['Pref'],col_f['Press']))
    raise ValueError

# ----------------------------------------------------------------
#
# return a complete parameter list
# i.e. contains all params from default with all changes from arglist applied
# note: params in arglist that do not occur in defaults are DISCARDED
#
def complete(defaults,arglist):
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
def apply(old,arglist):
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
def reduce(defaults,arglist):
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
def glob(parlist):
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
  list_fast=[]
  for x in RawFastData.split():
    list_fast += ecfile.find(RawDir,x)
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
    list_slow=[]
    for x in RawSlowData.split():
      list_slow += ecfile.find(RawDir,x)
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
def write(defaults,conf,ConfName=None,full=False):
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
    c = reduce(defaults,conf)
  else:
    raise TypeError('parameter "full" must be True or False')
  write_file(ConfName, c)

  return True
  # ----------------------------------------------------------------


#
# get a configuration value by group + name
#
def get(conf,name,group='',kind=None,unlist=True):
  if not isinstance(group,str):
    logging.error('group name must be type str but is {:s}'.format(type(group)))
    raise TypeError
  if not isinstance(name,str):
    logging.error('parameter name must be type str but is {:s}'.format(type(group)))
    raise TypeError
  if not isinstance(conf,dict):
    logging.error('conf name must be type dict but is {:s}'.format(type(group)))
    raise TypeError
  if group=='':
    token=name
  elif group.endswith('.'):
    token=group+name
  else:
    token='.'.join([group,name])
  for k,v in conf.items():
    if token.upper() == k.upper():
      val=v
      break
  else:
    # if for loop was not broken, i.e. token not found:
    logging.error('not in configuration: {:s}'.format(token))
    raise KeyError
  # split multiple values:
  if isinstance(val,(str,bytes)):
    ## NOT aware of quotes:
    # field=val.split()
    ## THIS is aware of quotes:
    # https://bytes.com/topic/python/answers/44243-quote-aware-string-splitting
    regex = re.compile(r'''
            '.*?' | # single quoted substring
            ".*?" | # double quoted substring
            \S+     # all the rest
            ''', re.VERBOSE)
    field=[unquote(x) for x in regex.findall(val)]
    ##
  else:
    field=[val]
  n=len(field)
  if n > 0:
    if kind == 'float':
      try:
        val=[float(x) for x in field]
      except:
        logging.error('value of token {:s} is no float'.format(token))
        raise ValueError
    elif kind == 'int':
      try:
        val=[int(float(x)) for x in field]
      except:
        logging.error('value of token {:s} is no float'.format(token))
        raise ValueError
    elif kind == 'bool':
      try:
        if (isinstance(val,(str,bytes)) and
            str(val).upper() in ['Y','YES','T','TRUE','.TRUE.']):
          val=True
        elif (isinstance(val,(str,bytes)) and
             str(val).upper() in ['N','NO','F','FALSE','.FALSE.']):
          val=False
        else:
          val=[bool(int(float(x))) for x in field]
      except:
        logging.error('value of token {:s} is no bool'.format(token))
        raise ValueError
    elif kind=='str' or kind is None:
      val=field
#      val=[unquote(x) for x in field]

    #
    # return single value as scalar, not list
    if unlist and hasattr(val, "__len__") and len(val)==1:
      val=val[0]
  else:
    val=[]
  return val
