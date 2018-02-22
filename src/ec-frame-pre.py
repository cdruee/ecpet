# -*- coding: utf-8 -*-
"""
Created on Thu Feb 22 18:23:45 2018

@author: clemens
"""

import argparse
#import datetime as dt
#import dateutil.parser
#import pytz
#import io,sys
#import re
#import os,glob
#import subprocess
#import tempfile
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
















def main():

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
  logging.basicConfig(level=logging_levels[logging_numeric])

  logging.normal('')
  logging.normal('EC-PeT Prepropressor')
  logging.normal('(c) 2018- Clemens Druee, Umweltmeteorologie, Uni Trier')
  logging.normal('')
  
  conf_current=ecconfig.read_file(args.conf)
  conf_default=ecconfig.read_file(ecconfig.default())
  conf = ecconfig.complete(conf_default,conf_current)

#  ! check some configuration errors
#  
#  IF (MIN(col_f(ux),col_f(uy),col_f(uz)) <= 0) THEN
#    WRITE (0,*) 'ERROR: less than three columns specified for wind'
#    STOP
#  END IF
#  IF (col_f(co2) <= 0) THEN
#    WRITE (0,*) 'WARNING: no column specified for CO2'
#  END IF
#  IF (col_f(h2o) <= 0) THEN
#    WRITE (0,*) 'WARNING: no column specified for water vapor'
#  END IF
#  IF (col_f(ts) <= 0) THEN
#    WRITE (0,*) 'WARNING: no column specified for T_sonic'
#  END IF
#  IF (col_f(diag_csat) <= 0) THEN
#    WRITE (0,*) 'WARNING: no column specified for CSAT3 diganostics'
#    flag_camp_none=.true.
#  END IF
#  IF (col_f(diag_irga) <= 0) THEN
#    WRITE (0,*) 'WARNING: no column specified for irga diganostics'
#    flag_irga_none=.true.
#  END IF
#  IF (col_s(spp) <= 0.AND.col_f(pres) <= 0) THEN
#    WRITE (0,*) "ERROR: no pressure column specified at all"
#    STOP
#  END IF
  
#  !     scan slow data input files
#  !     scan fast data input files
#  !     sort slow data input files
#  !     sort fast data input files

#  !     auto-detect processing time range
#   IF (dati == datf) THEN
#    timi=iftime(ifidx(1),1)
#    dati=timestr(timi)
#    timf=iftime(ifidx(nif),2)
#    datf=timestr(timf)
#    CALL log_info('auto-detected time range:'//dati//' to '//datf)
#  ELSE
#    CALL log_info('auto-detection of time range declined')
#    CALL log_info('time range to process:'//dati//' to '//datf)
#  
#  END IF
#  CALL log_info('averaging interval: '//istr(avi)//'s')
#  CALL log_insane('timi-timf: '//i8str(timi)//'-'//i8str(timf))
#  ninv=INT((timf-timi)/(1000_8*int8(avi)))
#  CALL log_info('intervals to process: '//istr(ninv))
 
#  ! loop intervals
#    ! determine if interval requires a new output file:
#    ! construct create name

  
  
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
  #
  #
  main()
