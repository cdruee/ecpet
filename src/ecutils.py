# -*- coding: utf-8 -*-
"""
Created on Thu Feb 22 21:31:22 2018

@author: clemens
"""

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
    print 's',suffix
    raise ValueError('unkown time unit "%s" in time interval string: %s'%(suffix,string))
  return factor*interval
