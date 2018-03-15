# -*- coding: utf-8 -*-
"""
Created on Tue Mar 13 19:58:34 2018

@author: druee
"""
import logging
import numbers
import numpy as np

import ecutils as ec

# ----------------------------------------------------------------
#
# get a configuration value from the QC group and test if it's a number
#
def getconf(conf,par):
  #nam='.'.join([ec.qc_prefix,par])
  nam=ec.qc_prefix+par
  try:
    val=conf[nam]
  except KeyError:
    logging.error('missing token in configuration: {:s}'.format(nam))
    raise KeyError
  if not isinstance(val, numbers.Number):
    try:
      val=float(val)
    except ValueError:
      logging.error('non-numeric value of configuration token {:s}'.format(nam))
      raise ValueError
  return val

# ----------------------------------------------------------------
#
# quality check
# check absolute limits of wind, temperture and gas composition
#
def limit(conf,dat):

  logging.insane('qc.limit')
  pn=['limu','limw','limtl','limth','limql','limqh','limcl','limch']
  pv={x:getconf(conf,x) for x in pn}
  
  flags={ '_'.join([ec.val[x],'lim']):0 for x in ec.metvar }
  
  dat['uh'] = np.sqrt( np.square(dat['ux']) + np.square(dat['uy']) )
  if np.amax(dat['uh']) > pv['limu'] :
    flags['ux']=2
    flags['uy']=2
    logging.debug('[limit] |v| > {:f} m/s'.format(pv['limu']))

  if np.amax(np.absolute(dat['uz'])) > pv['limw']:
    flags['uz']=2
    logging.debug('[limit] |w| > {:f} m/s'.format(pv['limw']))

  for tv in ['ts','tcoup']:
    if (np.amin(np.absolute(dat[tv])) < pv['limtl'] or
        np.amax(np.absolute(dat[tv])) > pv['limth'] ):
      flags[tv]=2
      logging.debug('[limit] {:s} outside [{:f},{:f}] C'.format(ec.stem[tv],pv['limtl'],pv['limtu']))

  if (np.amin(np.absolute(dat['qec'])) < pv['limql'] or
      np.amax(np.absolute(dat['qec'])) > pv['limqh'] ):
    flags['h2o']=2
    logging.debug('[limit] q outside [{:f},{:f}] g/kg'.format(pv['limql'],pv['limqh']))

  if (np.amin(np.absolute(dat['ppm'])) < pv['limcl'] or
      np.amax(np.absolute(dat['ppm'])) > pv['limch'] ):
    flags['h2o']=2
    logging.debug('[limit] q outside [{:f},{:f}] umol/mol'.format(pv['limcl'],pv['limch']))

  return flags
  
def vmspike (conf,dat):
#
# quality check
# remove spikes from values series, after Vickers & Mahrt (1997)


#!     in/out: values series               : real (mxn)
#!     in: mxn array dim.                : int
#!         Number of values                : int
#!         calc stdev over mov L-windows : int
#!         LIMIT for spikes (in stdevs)  : real
#!         INCrement LIMIT per iteration : real
#!         do not remove CONSecutive
#!            values classified as spikes  : int
#!         CRIT: flage more than .. spks :real
#!         Fill (><0) or nan (=0)spikes  : int
#!     out:FRACtion of spikes removed    : real
#!         FLAG for left spikes          : int
#!----------------------------------------------------------------------
#
#IMPLICIT NONE
#INTEGER, PARAMETER :: mxcons=16
#INTEGER, INTENT(IN) :: mxn,n,l,cons,f
#INTEGER, INTENT(OUT):: flag
#REAL, INTENT(INOUT) :: values(mxn)
#REAL, INTENT(IN)    :: limit,inc,crit
#REAL, INTENT(OUT)   :: frac
#INTEGER :: it,i,j,ii,nsum ,il,ir,concnt,nospike  &
#    ,removed, spike(mxn)
#REAL :: tresh,mean,stdv,trfac,vl,vr
#DOUBLE PRECISION :: summ,sumq
#LOGICAL :: rm(mxn)
#
#CALL log_insane('qcspike')
#rm=.false.
#flag=0
#removed=0
#! reset flags
#DO j=1,mxn
#  spike(j)=0
#END DO
#! start iteration
#nospike=mxn
#it=1
#DO WHILE (it <= 10.AND.nospike > 0) ! max. 10 Iterations
#!        print *,'starting iteration #',it
#  nospike = 0
#  trfac = (limit+inc*FLOAT(it))
#! cycle through values, initialize fast variance
#  summ = 0.
#  sumq = 0.
#  nsum=0
#  DO j=1,l
#    IF (notnan(values(j))) THEN
#      summ = summ + DBLE(values(j))
#      sumq = sumq + DBLE(values(j)*values(j))
#      nsum=nsum+1
#    END IF
#  END DO
#  DO i=1,n
#!          if (mod(i,1000).eq.0) print *,'iteration #'//rstr(it)//' point #',i
#! define mowing window-borders
#    il = i-l/2
#    ir = il+l-1
#    IF (il < 1) THEN
#    ELSE IF (il == 1) THEN
#      il = 1
#      ir = l
#    ELSE IF (ir > n) THEN
#      il = n-l+1
#      ir = n
#    ELSE
#      IF (notnan(values(il))) THEN
#        summ = summ -DBLE(values(il-1))
#        sumq = sumq -DBLE(values(il-1)*values(il-1))
#        nsum=nsum-1
#      END IF
#      IF (notnan(values(il))) THEN
#        summ = summ +DBLE(values(ir))
#        sumq = sumq +DBLE(values(ir)*values(ir))
#        nsum=nsum+1
#      END IF
#    END IF
#! calculate stddev
#    IF (nsum > 2) THEN
#      stdv = SQRT(SNGL(sumq-summ*summ/DBLE(nsum))/FLOAT(nsum-1))
#      mean = SNGL(summ)/FLOAT(nsum)
#    ELSE
#      stdv=nan
#      mean=nan
#    END IF
#! flag value
#    tresh = trfac*stdv  ! increase thresh. with iteration
#    IF (notnan(mean).AND.notnan(values(i))) THEN
#      IF (ABS(values(i)-mean) > tresh) THEN
#!              print *,'spike detected at',i
#        spike(i) = 1
#      ELSE
#        spike(i) = 0
#      END IF
#    ELSE
#      spike(i) = 0
#    END IF
#  END DO
#! count number of consecutive ouliers
#  concnt = 0
#  DO i=1,n
#    IF (spike(i) > 0) THEN
#      concnt = concnt+1
#      spike((i-concnt+1):i)=concnt
#    ELSE
#      concnt=0
#    END IF
#  END DO
#! loop values to look for oultiers
#  i=1
#  DO WHILE (i <= n)
#    IF (spike(i) > 0) THEN
#! remove short sequences of outliers as spikes
#      IF(spike(i) < cons) THEN
#        il=i-1
#        ir=i+spike(i)
#        IF (il >= 1) THEN
#          vl=values(il)
#        ELSE
#          vl=nan
#        END IF
#        IF (ir <= n) THEN
#          vr=values(ir)
#        ELSE
#          vr=nan
#        END IF
#        IF (notnan(vl).AND.notnan(vr)) THEN
#          DO ii=il+1,ir-1
#            IF (f /= 0) THEN ! interpolate spike
#              values(ii)=vl+(vr-vl)*REAL(ii-il)/REAL(ir-il)
#            ELSE            ! set nan spike
#              values(ii)=nan
#            END IF
#          END DO
#          rm(ii)=.true.
#        ELSE
#          DO ii=il+1,ir-1
#            values(ii)=nan
#            rm(ii)=.true.
#          END DO
#        END IF
#      ELSE
#! mark longer sequences of outliers as no-spike
#        spike(i:(i+spike(i)-1))=0
#      END IF
#! advance values position
#      i=i+spike(i)
#    ELSE
#      i=i+1
#    END IF
#  END DO
#! count spikes left and removed
#  nospike=0
#  removed=0
#  DO i=1,n
#    IF (spike(i) > 0) nospike=nospike+1
#    IF (rm(i)) removed=removed+1
#  END DO
#  it=it+1
#END DO
#frac=REAL(removed)/REAL(n)
#CALL log_debug('iteration #'//istr(it)//' spikes removed:'//istr(removed))
#IF (removed > INT(FLOAT(n)*crit)) THEN
#  flag = 1
#  CALL log_debug('[qcspike] numerous spikes :'//istr(nint(frac*100.))//'%')
#END IF
#IF (nospike > 0) THEN
#  flag = 2
#  CALL log_warning('[qcspike] not all spikes removed')
#END IF
#END SUBROUTINE

  return flags
  