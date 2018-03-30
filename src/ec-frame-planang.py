# -*- coding: utf-8 -*-


import argparse
#import datetime as dt
import dateutil.parser
#import pytz
import io
#import sys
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
import ecfile
import ecconfig 
import ecdb
import ecutils as ec
import ecqc as qc

def planarfit(conf):
  pass

#----------------------------------------------------------------
#
# user interface
#
def main():
  parser = argparse.ArgumentParser(
    description='EC-PeT planar fit')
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
  logging.normal('EC-PeT Planar Fit')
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
  logging.info('calling planar fit')
  planarfit(conf)
  logging.info('finished planar fit')
  
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
  #
  #
  main()
