# -*- coding: utf-8 -*-
"""
Created on Tue Mar 13 19:58:34 2018

@author: druee
"""

def limit(u,v,w,t,q,ppm,mxn,n
    ,limu,limw,limtl,limth,limql,limqh,limcl,limch ,flags):

#!----------------------------------------------------------------------
#!     Quality check:
#!     Check if hidden lag between detrended w-WInd and detrended data
#!     in : U-wind series      : real (mxn)
#!          V-wind series      : real (mxn)
#!          W-wind series      : real (mxn)
#!          Temp.  series      : real (mxn)
#!          Q spec. hum. series: real (mxn)
#!          HeaDing of u Input : real (mxn)
#!          MXN array dim.     : int
#!          Number of data     : int
#!          out of range FLAG  : logical
#!----------------------------------------------------------------------


  logging.insane('qclimit')
  flags=0
  fail=FALSE.
  DO i=1,n
    IF(notnan(u(i)).AND.notnan(v(i))) THEN
      uh = SQRT(u(i)*u(i)+v(i)*v(i))
      IF (uh > limu.AND..NOT.fail) THEN
        fail = .true.
        flags(1)=2
        flags(2)=2
        logging.debug('[qclimit] uh > '//rstr(limu)//' m/s :'//rstr(uh))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(w(i))) THEN
      IF (ABS(w(i)) > limw.AND..NOT.fail) THEN
        fail = .true.
        flags(3)=2
        logging.debug('[qclimit] |w| > '//rstr(limw)//' m/s :'//rstr(w(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(t(i))) THEN
      IF (((t(i) > limth).OR.(t(i) < limtl)).AND..NOT.fail) THEN
        fail = .true.
        flags(4)=2
        logging.debug('[qclimit] '//rstr(limtl)//' .. t .. '//rstr(limth)//' C:'//rstr(t(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(q(i))) THEN
      IF (((q(i) > limqh).OR.(q(i) < limql)).AND..NOT.fail) THEN
        fail = .true.
        flags(5)=2
        logging.debug('[qclimit] '//rstr(limql)//' .. q .. '//rstr(limqh)//' g/kg:'//rstr(q(i)))
      END IF
    END IF
  END DO
  fail=.FALSE.
  DO i=1,n
    IF(notnan(ppm(i))) THEN
      IF (((ppm(i) > limch).OR.(ppm(i) < limcl)).AND..NOT.fail)THEN
        fail = .true.
        flags(6)=2
        logging.debug('[qclimit] '//rstr(limcl)//' .. ppm(co2) .. '//rstr(limch )//' umol/mol:'//rstr(ppm(i)))
      END IF
    END IF
  END DO

END SUBROUTINE
