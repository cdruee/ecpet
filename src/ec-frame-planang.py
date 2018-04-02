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


#-----------------------------------------------------------------------

def amount(x):
  # concert argument to array
  try:
    x=np.array(x)
  except:
    logging.error('argument does not coerce to array')
    raise TypeError
  # check if argument is vector
  if len(usum.shape) != 1:
    logging.error('argument does not coerce to vector')
    raise TypeError
  # calculate amount
  return np.sqrt((x*x).sum())
  
#-----------------------------------------------------------------------
#
# planarfit
#
#C     Subroutine computes angles and untilt-matrix needed for
#C     tilt correction of Sonic data, using Planar Fit
#C     Method, as described in James M. Wilczak et al (2001), 'Sonic
#C     Anemometer tilt correction algorithms', Boundary Meteorology 99: 127:150
#C     References to formulae are to this article.
#C     The planar fit matrix is extended with an additional yaw-correction
#C     to turn the first coordinate into the direction of the mean wind
#C     over all runs. This extra rotation makes results from different
#C     eddy-covariance systems comparable.
#C     Furthermore, there is the option to determine a planar fit for
#C     a single run (using all individual samples within a run,
#C     rather than the mean velocities from a collection of runs as
#C     in the classic planar fit method).
#
# ec-pack name: EC_C_T01
#               EC_C_T02 (included)
#
# parameters:
#   dowbias: boolean
#     compute bias in mean vertical wind (False)
#     implies that the mean vertical wind over all
#     runs is assumed to be zero
#   singlerun: boolean
#     determine rotation for a single run
#   umean: pandas.dataframe(columns=['ux','uy','uz']
#     matrix of run mean velocity vectors
# returns:
#   apf: matrix(float(3,3))
#     the planar fit 3*3 untilt-matrix
#   alpha: np.float64
#     tiltangle alpha in degrees
#   beta: np.float64
#     tiltangle beta in degrees
#   gamma: np.float64
#     Fixed yaw-angle in degrees associated with mean over all runs
#   wbias: np.float64
#     The bias in the vertical velocity
#
def planarfit(dowbias,singlerun,umean):
  #-----------------------------------------------------------------------

  #
  # Make all sums of mean velocity components and of products of
  # mean velocity components in relation W.48
  usum=umean.mean(axis=0)
  uusum=(umean*umean).mean(axis=0)

  
  if not singlerun:
    # determine rotation for all runs
    if dowbias:
      # compute bias in mean vertical wind
      #C
      #C Make matrix in relation W.48
      #C
      #          S(1,1) = 1.D0
      #          S(1,2) = USum(1)
      #          S(1,3) = USum(2)
      #          S(2,1) = USum(1)
      #          S(2,2) = UUSum(1,1)
      #          S(2,3) = UUSum(1,2)
      #          S(3,1) = USum(2)
      #          S(3,2) = UUSum(1,2)
      #          S(3,3) = UUSum(2,2)
      s=pd.DataFrame([[      0.,    usum[0],    usum[1] ],
                      [ usum[0], uusum[0,0], uusum[0,1] ],
                      [ usum[1], uusum[0,1], uusum[1,1] ]])
      #C
      #C Invert this matrix
      #C
      #          CALL EC_M_InvM(S,Sinv)
      sinv=pd.DataFrame(np.linalg.pinv(s.values), s.columns, s.index)
      #C
      #C Make RHS of relation W.48
      #C
      #          x(1) = USum(3)
      #          x(2) = UUSum(1,3)
      #          x(3) = UUSum(2,3)
      x=[ usum[2],uusum[0,2],uusum[1,2] ]
      #C
      #C Calculate coefficients b0, b1 and b2 in relation W.48
      #C
      #          CALL EC_M_MapVec(SInv,x,b(0))
      #
        #C SYNOPSIS
        #C     CALL EC_M_MapVec(a,x,y)
        #C FUNCTION
        #C     Calculates the image of "x" under the map "a"; y(i) = a(ij)x(j)
      b=sinv.dot(x)
      #C
      #C Find the bias in the vertical velocity via relation W.39
      #C
      #          WBias = b(0)
      wbias=b[0]
    else:
      #C
      #C Make the sub-matrix of relation W.48 for a plane through origin
      #C
      #          SS2(1,1) = UUSum(1,2)
      #          SS2(1,2) = UUSum(2,2)
      #          SS2(2,1) = UUSum(1,1)
      #          SS2(2,2) = UUSum(2,1)
      ss2=pd.DataFrame(data=[ [uusum[0,1],uusum[1,1] ],
                              [uusum[0,0],uusum[1,0] ]])
      #C
      #C Invert this matrix
      #C
      #          CALL EC_M_InvM2(SS2,SS2inv)
      ss2inv=pd.DataFrame(np.linalg.pinv(ss2.values), ss2.columns, ss2.index)
      #C
      #C Make RHS of relation W.48 for this submatrix
      #C
      #          x(1) = UUSum(2,3)
      #          x(2) = UUSum(1,3)
      x=[ uusum[1,2],uusum[0,2] ]
      #C
      #C Calculate coefficients b1 and b2 in relation W.48
      #C
      #          CALL EC_M_Map2Vec(SS2Inv,x,b(1))
      b=ss2inv.dot(x)
      #C
      #C Assume that the calibration of the sonic is ok and has no bias in w
      #C
      #          WBias = 0.D0
      wbias=0.
  else:
    # Wilczak et al. (2001) Appendix A: Matlab example code
    #    flen=length(u);
    #    su=sum(u);
    #    sv=sum(v);
    #    sw=sum(w);
    #    suv=sum(u v );
    #    suw=sum(u w );
    #    svw=sum(v ∗ w 0 );
    #    su2=sum(u ∗ u 0 );
    #    sv2=sum(v ∗ v 0
    flen=len(umean.index)
    su=umean['ux'].sum()
    sv=umean['uy'].sum()
    sw=umean['uz'].sum()
    suv=(umean['ux']*umean['uy']).sum()
    suw=(umean['ux']*umean['uz']).sum()
    svw=(umean['uy']*umean['uz']).sum()
    su2=(umean['ux']*umean['ux']).sum()
    sv2=(umean['uy']*umean['uy']).sum()
    #    H=[flen su sv; su su2 suv; sv suv sv2]
    H=pd.DataFrame([[flen,  su, sv ],
                    [  su, su2, suv],
                    [  sv, suv, sv2]])
    #    g=[sw suw svw]
    g=[sw, suw, svw]
    #    x=H\g
    b=H.div(g)
  #C
  #C Construct the factors involved in the planar angles
  #C
  #      Sqrt1 = SQRT(b(2)*b(2)+1)
  #      Sqrt2 = SQRT(b(1)*b(1)+b(2)*b(2)+1)
  sqrt1 = np.sqrt(b[1]*b[1]+1.)
  sqrt2 = np.sqrt(b[0]*b[0]+b[1]*b[1]+1.)
  #C
  #C Planar tilt angles alpha and beta in relation W.44
  #C
  #      SinAlpha = -b(1)/Sqrt2
  #      CosAlpha = Sqrt1/Sqrt2
  #      SinBeta = b(2)/Sqrt1
  #      CosBeta = 1.D0/Sqrt1
  sinalpha = -b[0]/sqrt2
  cosalpha = sqrt1/sqrt2
  sinbeta = b[1]/sqrt1
  cosbeta = 1./sqrt1
  #
  #      Alpha = 180.D0/Pi*ATAN2(SinAlpha,CosAlpha)
  #      Beta = 180.D0/Pi*ATAN2(SinBeta,CosBeta)
  alpha = np.atan2(sinalpha,cosalpha)/ec.deg2rad
  beta  = np.atan2(sinbeta,cosbeta)/ec.deg2rad
  #C
  #C Planar (un-)tilt matrix P from relation W.36
  #C
  #      Apf(1,1) = CosAlpha
  #      Apf(1,2) = SinAlpha*SinBeta
  #      Apf(1,3) = -SinAlpha*CosBeta
  #      Apf(2,1) = 0.D0
  #      Apf(2,2) = CosBeta
  #      Apf(2,3) = SinBeta
  #      Apf(3,1) = SinAlpha
  #      Apf(3,2) = -CosAlpha*SinBeta
  #      Apf(3,3) = CosAlpha*CosBeta
  apf=pd.DataFrame([[cosalpha, sinalpha*sinbeta,-sinalpha*cosbeta],
                    [      0.,          cosbeta,          sinbeta],
                    [sinalpha,-cosalpha*sinbeta, cosalpha*cosbeta]],
                   index=range(3),columns=range(3))
  #C
  #C Additional yaw-correction to align the first coordinate axis with
  #C the mean velocity over all runs according to relation W.45
  #C
  #      CALL EC_M_MapVec(Apf,USum,USum)
  usum=apf.dot(usum)
  #
  #      UHor = (USum(1)**2+USum(2)**2)**0.5D0
  #      SinGamma = USum(2)/UHor
  #      CosGamma = USum(1)/UHor
  #      Gamma = 180.D0*ACOS(CosGamma)/PI
  #      IF (SinGamma.LT.0.D0) Gamma = 360.D0-Gamma
  #      IF (Gamma.GT.180.D0) Gamma = Gamma-360.D0
  uhor = amount(usum[0:1])
  singamma = usum[1]/uhor
  cosgamma = usum[0]/uhor
  gamma = np.mod( np.arccos(cosgamma)/ec.deg2rad, 360.)

  #
  #      Yaw(1,1) = CosGamma
  #      Yaw(1,2) = SinGamma
  #      Yaw(1,3) = 0.D0
  #      Yaw(2,1) = -SinGamma
  #      Yaw(2,2) = CosGamma
  #      Yaw(2,3) = 0.D0
  #      Yaw(3,1) = 0.D0
  #      Yaw(3,2) = 0.D0
  #      Yaw(3,3) = 1.D0
  yaw=pd.DataFrame([[ cosgamma, singamma, 0.],
                    [-singamma, cosgamma, 0.],
                    [       0.,       0., 1.]],
                   index=range(3),columns=range(3))
  #
  #      CALL EC_M_MMul(Yaw,Apf,Apf)
  apf=yaw.dot(apf)                   

  return apf,alpha,beta,gamma,wbias


#----------------------------------------------------------------
def process_angles(conf,intervals):
  pass

def fit_intervals(conf,intervals):
  plfitint=conf['PlfitInterval']
  
  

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
  # get configuration
  #
  conf_current=ecconfig.read_file(args.conf)
  conf_default=ecconfig.read_file(ecconfig.default())
  conf = ecconfig.complete(conf_default,conf_current)
  #
  logging.normal('performing basic check of configuration')
  ecconfig.check_basic(conf)
  #
  # get interval data frame
  #
  intervals=ecdb.retrieve_df(station_name='work',table_name='intervals')
  #
  # get intervals to apply planar fit
  #
  intervals=fit_intervals(conf,intervals)
  #
  # run main routine
  #
  logging.info('calling planar fit')
  intervals=process_angles(conf,intervals)
  logging.info('finished planar fit')
  
#----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
  #
  #
  main()
