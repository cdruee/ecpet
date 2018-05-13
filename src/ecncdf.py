# -*- coding: utf-8 -*-
"""
 Module    : ecncdf
 Purpose   : to do eddy correlation calculations
 Author    : Clemens Druee, Universitaet Trier
 
 This module was inspired by the program
 ec_ncdf.f, part of ECPACK that was initially 
 written by Arjan van Dijk (Wageningen University, later 
 IMAU/Utrecht University, both The Netherlands), than 
 improved and maintained Arnold Moene (Wageningen
 University, The Netherlands)

@author: druee
"""
import logging
import numpy as np
import pandas as pd
from multiprocessing import Pool

import ecconfig
import ecdb
import ecpack
import ecutils as ec


def averag(x):
  pass
  #C
  #C From large time-series we extract mean quantities and co-variances.
  #C For both mean values and for covariances the tolerances are estimated.
  #C
  #C NAME
  #C     EC_M_Averag
  #C INPUTS
  #C     x      : [REAL*8(NMax,MMax)]
  #C              Array with calibrated samples.
  #C               First index counts quantities; second counter
  #C               counts samples. Only the first N quantities
  #C               and the first M samples are used.
  #C     Flag   : [LOGICAL(NMax, MMax)]
  #C               If flag(j,i) is true, then quantity j in sample
  #C              i is not ok.
  #C OUTPUTS
  #C     Mean   : The average value array x. Only samples with Flag = 0 
  #C              are used.
  #C     TolMean: tolerance of Mean, defined as 2 * sigma / sqrt(NIndep)
  #C              where sigma is the standarddeviation of the quantities
  #C              and where the number of independent samples is estimated
  #C              as twice the number of sign-changes of the fluctuations
  #C              of the respective quantities around their means.
  #C     Cov    : [REAL*8(NMax,NMax)]  
  #C              covariances
  #C     TolCov : [REAL*8(NMax,NMax)]
  #C              tolerances of Cov, estimated in same way as tolerances 
  #C              of mean.
  #C     MIndep : [INTEGER(NMAx)] 
  #C              Number of independent samples in time series from
  #C              which means are calculated
  #C     CIndep : [INTEGER(NMAx,NMAx)]  
  #C              Number of independent samples in time series from 
  #C              which covariances are calculated
  #C     Mok    : [INTEGER(NMax)]
  #C              number of valid samples for each quantity
  #C     Cok    : [INTEGER(NMax,NMax)]
  #C              number of valid samples for each combination of 
  #C              two quantities


  #C
  #C Initialise the arrays
  #C
  #      DO i=1,NMax
  #        RawMean(i) = 0.D0
  #        Mean(i) = 0.D0
  #        TolMean(i) = 0.D0
  #        Mok(i) = 0
  #        DO j=1,NMax
  #          Cov(i,j) = 0.D0
  #          TolCov(i,j) = 0.D0
  #          Cok(i,j) = 0
  #        ENDDO
  #      ENDDO
  #C
  #C Find a rough estimate for the mean
  #C
  #      DO i=1,M
  #        DO j=1,N
  #          IF (.NOT.Flag(j,i)) THEN
  #            Mok(j) = Mok(j) + 1
  #            RawMean(j) = RawMean(j) + x(j,i)
  #          ENDIF
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        IF (Mok(j).GT.0) RawMean(j) = RawMean(j)/DBLE(Mok(j))
  #      ENDDO
  #C
  #C Find final estimates for mean
  #C
  #      DO i=1,M
  #        DO j=1,N
  #          IF (.NOT.Flag(j,i)) THEN
  #            Mean(j) = Mean(j) + (x(j,i) - RawMean(j))
  #          ENDIF
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        IF (Mok(j).GT.0) THEN
  #          Mean(j) = Mean(j)/DBLE(Mok(j))
  #          Mean(j) = Mean(j) + RawMean(j)
  #        ELSE
  #          Mean(j) = DUMMY
  #        ENDIF
  #      ENDDO
  means=x.mean(skipna=True)
  #C
  #C Find (co-)variances and from them the tolerances of the mean
  #C
  #      DO j=1,N
  #        NChange(j,j) = 0
  #        NMin(j,j) = 0
  #        NPlus(j,j) = 0
  #        PrevPrime(j) = 0
  #      ENDDO
  #
  #      DO i=1,M
  #        DO j=1,N
  #          IF (.NOT.Flag(j,i)) THEN
  #            xPrime(j) = x(j,i) - Mean(j)
  #            IF (xPrime(j).LT.0.D0) NMin(j,j) = NMin(j,j)+1
  #            IF (xPrime(j).GT.0.D0) NPlus(j,j) = NPlus(j,j)+1
  #            IF (i.GT.1) THEN
  #              IF (PrevPrime(j)*xPrime(j).LE.0.D0)
  #     &                NChange(j,j) = NChange(j,j) + 1
  #            ENDIF
  #            PrevPrime(j) = xPrime(j)
  #          ENDIF
  #        ENDDO
  #
  #
  #        DO j=1,N
  #          DO k=j,N
  #            IF (.NOT.(Flag(j,i).OR.Flag(k,i))) THEN
  #              Cok(j,k) = Cok(j,k) + 1
  #              Cov(j,k) = Cov(j,k) + xPrime(j)*xPrime(k)
  #            ENDIF
  #          ENDDO
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        DO k=j,N
  #          IF (Cok(j,k).GT.0) THEN
  #             Cov(j,k) = Cov(j,k)/DBLE(Cok(j,k))
  #          ELSE
  #             Cov(j,k) = DUMMY
  #          ENDIF
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        DO k=1,N
  #          IF (k.LT.j) Cov(j,k) = Cov(k,j)
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        PSwap = 2.D0*DBLE(NMin(j,j))*DBLE(NPlus(j,j))/
  #     &    DBLE(NMin(j,j) + NPlus(j,j))**2.D0
  #        MIndep(j) = INT(DBLE(NChange(j,j))/PSwap) - 1
  #        MIndep(j) = MAX(MIndep(j),1)
  #        IF (Cok(j,j).GT.0.AND.MIndep(j).NE.0.AND.
  #     &      Cov(j,j).NE.DUMMY.AND.Cov(j,j).GE.0.D0) THEN
  #           TolMean(j) = 2.D0*(Cov(j,j)/DBLE(MIndep(j)))**0.5D0
  #        ELSE
  #           TolMean(j) = DUMMY
  #        ENDIF
  #      ENDDO

  # count sign changes
  nminus=     { c:sum(np.sign(x[c]) < 0) for c in x.columns}
  nplus =     { c:sum(np.sign(x[c]) > 0) for c in x.columns}
  nchange = { c:sum(np.sign(x[c]).diff() != 0) for c in x.columns}
  # substract mean from each column
  prime = x-x.mean()
  #ist ok:   https://github.com/pandas-dev/pandas/issues/16837
  covs = prime.cov()
  pswap = 2.*nminus*nplus / (nminus+nplus)^2
  mindep = np.max([ round(nchange/pswap) - 1 , 1 ])
  tolmean = {c:2.*np.sqrt(covs.loc[c,c]/mindep[c]) for c in x.columns}
  #C
  #C Find tolerances for (co-)variances
  #C
  #      DO i=1,M
  #        DO j=1,N
  #          IF (.NOT.Flag(j,i)) THEN
  #            xPrime(j) = x(j,i) - Mean(j)
  #          ENDIF
  #        ENDDO
  #        DO j=1,N
  #          DO k=j,N
  #            IF (.NOT.(Flag(j,i).OR.Flag(k,i))) THEN
  #              dTolCov(j,k)=xPrime(j)*xPrime(k)-Cov(j,k)
  #              TolCov(j,k)=TolCov(j,k)+dTolCov(j,k)**2
  #            ENDIF
  #          ENDDO
  #        ENDDO
  #      ENDDO
  #
  #      DO j=1,N
  #        DO k=j,N
  #C
  #C Here we estimate the number of independent contributions to the
  #C covariance by counting the least number of independent contributions
  #C to either of the factors.
  #C
  #             CIndep(j,k) = MIN(MIndep(j),MIndep(k))
  #C
  #C Calculate the standard deviation of the instantaneous contributions
  #C to the covariances.
  #C
  #          IF (Cok(j,k).GT.0.AND.TolCov(j,k).GE.0
  #     &        .AND.CIndep(j,k).GE.0) THEN
  #             TolCov(j,k)=TolCov(j,k)/DBLE(Cok(j,k))
  #             TolCov(j,k) = TolCov(j,k)/DBLE(CIndep(j,k))
  #C
  #C Tolerance is defined as 2*sigma, where sigma is standard deviation
  #C
  #             TolCov(j,k) = 2.D0*TolCov(j,k)**0.5D0
  #          ELSE
  #             CIndep(j,k) = 0
  #             TolCov(j,k) = DUMMY
  #          ENDIF
  #        ENDDO
  #      ENDDO
  tolcov=pd.DataFrame(np.nan,columns=x.columns,index=x.columns)
  cindep=pd.DataFrame(np.nan,columns=x.columns,index=x.columns)
  for i in x.columns:
    for j in x.columns:
       #C Calculate the standard deviation of the instantaneous contributions
       #C to the covariances.
       tolcov[i,j]=np.nanmean((prime[i]*prime[j]-covs[i,j])**2)
       #C Here we estimate the number of independent contributions to the
       #C covariance by counting the least number of independent contributions
       #C to either of the factors.
       cindep[i,j]=np.nanmin([mindep[i],mindep[j]])
       #C Tolerance is defined as 2*sigma, where sigma is standard deviation
       tolcov[i,j]=2.*np.sqrt(tolcov[i,j]/cindep[i,j])

  return means,tolmean,covs,tolcov,mindep,cindep

# ----------------------------------------------------------------
#
def cmain(conf,interval,means,dat):
  pass
  #C NAME
  #C     EC_C_MAIN
  #C FUNCTION
  #C     Integrated correction routine applying ALL (user-selected)
  #C     corrections in this library on mean values and covariances.
  #C     All intermediate results can be output to a file.
  #C     Moreover they are returned to the calling routine in
  #C     respective variables.
  #C INPUTS
  #C     (outputs and combined inputs/outputs are given as well,
  #C     but also under OUTPUT)
  #C     OutF    : [INTEGER]
  #C               Unit number of file for intermediate results
  #C     DoPrint : [LOGICAL]
  #C               Print intermediate results ?
  #C     Mean    : [REAL*8(NMax)] (in/out)
  #C               Mean values of all calibrated signals
  #C     NMax    : [INTEGER]
  #C               Size of arrays with calibrated signals
  #C     N       : [INTEGER]
  #C               Actual number of calibrated signals
  #C     TolMean : [REAL*8(NMax)] (in/out)
  #C               Tolerances in mean values of all calibrated signals
  #C     Cov     : [REAL*8(NMax,NMax)] (in/out)
  #C               Covariances of all calibrated signals
  #C     TolCov  : [REAL*8(NMax,NMax)] (in/out)
  #C               Tolerances in covariances of all calibrated signals
  #C     DoCorr  : [LOGICAL](NMaxCorr)
  #C               which corrections to do?
  #C     PCorr   : [LOGICAL](NMaxCorr)
  #C               intermediate results of which corrections?
  #C     ExpVar  : [REAL*8](NMaxExp)
  #C               array with experimental settings
  #C     DirYaw  : [REAL*8] (out)
  #C               Yaw angle (degrees)
  #C     DirPitch: [REAL*8] (out)
  #C               Pitch angle (degrees)
  #C     DirRoll : [REAL*8] (out)
  #C               Roll angle (degrees)
  #C     SonFactr: [REAL*8(NMax)] (out)
  #C               Correction factor due to Schotanus correction for
  #C               covariance of sonic temperature with each calibrated
  #C               signal.
  #C     O2Factor: [REAL*8(NMax)] (out)
  #C               Correction factor due to oxygen correction for
  #C               covariance of humidity with each calibrated
  #C     CalSonic: [REAL*8(NQQ)]
  #C               Calibration info for sonic anemometer
  #C     CalTherm: [REAL*8(NQQ)]
  #C               Calibration info for thermocouple
  #C     CalHyg  : [REAL*8(NQQ)]
  #C               Calibration info for hygrometer
  #C     CalCO2  : [REAL*8(NQQ)]
  #C               Calibration info for CO2 sensor
  #C     FrCor   : [REAL*8(NMax,NMax)] (out)
  #C               Correction factors for covariances for frequency
  #C               response
  #C     P       : [REAL*8]
  #C               Atmospheric pressure (Pa)
  #C     Have_Cal : [LOGICAL(NMax)]
  #C               Calibrated signal available for given quantity ?
  #C     DoIterate : [LOGICAL]
  #C               Perform iteration to account for interedependce of corrections
  #C     MaxIter  : [INTEGER]
  #C               Max number of such iterations
  #C OUTPUT
  #C     Mean    : [REAL*8(NMax)] (in/out)
  #C               Mean values of all calibrated signals
  #C     TolMean : [REAL*8(NMax)] (in/out)
  #C               Tolerances in mean values of all calibrated signals
  #C     Cov     : [REAL*8(NMax,NMax)] (in/out)
  #C               Covariances of all calibrated signals
  #C     TolCov  : [REAL*8(NMax,NMax)] (in/out)
  #C               Tolerances in covariances of all calibrated signals
  #C     DirYaw  : [REAL*8] (out)
  #C               Yaw angle (degrees)
  #C     DirPitch: [REAL*8] (out)
  #C               Pitch angle (degrees)
  #C     DirRoll : [REAL*8] (out)
  #C               Roll angle (degrees)
  #C     SonFactr: [REAL*8(NMax)] (out)
  #C               Correction factor due to Schotanus correction for
  #C               covariance of sonic temperature with each calibrated
  #C               signal.
  #C     O2Factor: [REAL*8(NMax)] (out)
  #C               Correction factor due to oxygen correction for
  #C               covariance of humidity with each calibrated
  #C     FrCor   : [REAL*8(NMax,NMax)] (out)
  #C               Correction factors for covariances for frequency
  #C               response
  #C     WebVel  : [REAL*8] (out)
  #C               Webb velocity


  #C A Hack: Just set Qschot to QSonic (name confusion, apparently)
  #      QSchot = QSonic
  #C
  #C
  #C Perform a tilt-correction of the whole system using KNOWN (!!!!!!) angles.
  #C Used to compensate for KNOWN miss-alignment!!!!!
  #C The classic "tilt-corrections", which turn Mean(V), Mean(W) and Cov(W,V)
  #C to zero, to are carried out later!!!!!!
  #C If no fixed tilt-angles are known, this subroutine may be skipped.
  #C
  #C
  #      IF (DoCorr(QCTilt)) THEN
  #        CALL EC_C_T06(ExpVar(QEPreYaw),Yaw)
  #        CALL EC_C_T05(Mean,NMax,N,Cov,Yaw)
  #        CALL EC_C_T08(ExpVar(QEPrePitch),Pitch)
  #        CALL EC_C_T05(Mean,NMax,N,Cov,Pitch)
  #        CALL EC_C_T10(ExpVar(QEPreRoll),Roll)
  #        CALL EC_C_T05(Mean,NMax,N,Cov,Roll)
  #        CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #
  #        IF (QTilt) THEN
  #          CALL EC_G_ShwHead(OutF,
  #     &    'Averages of data after fixed tilt-correction: ')
  #          CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #        ENDIF
  #      ENDIF
  #C
  #C
  #C Perform classic yaw-correction : Mean(V) --> 0
  #C
  #C
  #      IF (DoCorr(QCYaw)) THEN
  #        CALL EC_C_T07(Mean(U),Mean(V),DirYaw)
  #        CALL EC_C_T06(DirYaw,Yaw)
  #        CALL EC_C_T05(Mean,NMax,N,Cov,Yaw)
  #
  #        CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #
  #        IF (QYaw) THEN
  #          WRITE(OutF,*)
  #          WRITE(OutF,*) 'Yaw angle = ',DirYaw,' degrees'
  #          CALL EC_G_ShwHead(OutF,
  #     &             'After yaw-correction (Mean(V) -> 0) : ')
  #          CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #        ENDIF
  #      ENDIF
  #C
  #C
  #C Perform classic pitch-correction : Mean(W) --> 0
  #C
  #C
  #      IF (DoCorr(QCPitch)) THEN
  #        CALL EC_C_T09(Mean(U),Mean(W),DirPitch)
  #        IF (ABS(DirPitch).LE. ExpVar(QEPitchLim)) THEN
  #          CALL EC_C_T08(DirPitch,Pitch)
  #          CALL EC_C_T05(Mean,NMax,N,Cov,Pitch)
  #        ENDIF
  #        CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #
  #        IF (QPitch) THEN
  #          WRITE(OutF,*)
  #          WRITE(OutF,*) 'Pitch angle = ',DirPitch,' degrees'
  #          CALL EC_G_ShwHead(OutF,
  #     &         'After pitch-correction (Mean(W) -> 0) : ')
  #          CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #        ENDIF
  #      ENDIF
  #C
  #C
  #C Perform classic roll-correction : Cov(W,V) --> 0
  #C
  #C
  #      IF (DoCorr(QCRoll)) THEN
  #        CALL EC_C_T11(Cov(V,V),Cov(V,W),Cov(W,W),DirRoll)
  #        IF (ABS(DirRoll) .LE. ExpVar(QERollLim)) THEN
  #          CALL EC_C_T10(DirRoll,Roll)
  #          CALL EC_C_T05(Mean,NMax,N,Cov,Roll)
  #        ENDIF
  #        CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #
  #        IF (QRoll) THEN
  #          WRITE(OutF,*)
  #          WRITE(OutF,*) 'Roll angle = ',DirRoll,' degrees'
  #          CALL EC_G_ShwHead(OutF,
  #     &          'After roll-correction (Cov(V,W) -> 0) : ')
  #          CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #        ENDIF
  #      ENDIF
  #C
  #C Reset the coveriances for which no data available
  #C
  #      CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #C
  #C Now we need to know if and which temperature we have. Default to
  #C Sonic temperature
  #C
  #      IF (HAVE_CAL(TSonic)) THEN
  #         WhichTemp = Tsonic
  #      ELSE IF (Have_CAL(TCouple)) THEN
  #         WhichTemp = TCouple
  #      ELSE
  #         WhichTemp = -1
  #      ENDIF
  #C
  #C The following correction are optionally iterated to
  #C account for their interdependence
  #C Oncley et al.(2007) 'The Energy Balance Experiment EBEX-2000.
  #C Part I: overview and energy balance ' Boundary-Layer Meteorology,
  #C 123, 1-28 10.1007/s10546-007-9161-1
  #C
  #      IF (DoIterate) then
  #        NIter=MaxIter
  #      ELSE
  #        NIter=1
  #      ENDIF
  #      IIter=1
  #      ICov=Cov   ! save initial covariance matrix and Temperature
  #      ITso=Mean(TSonic)
  #      DO WHILE (IIter.eq.1.or.
  #     &         (IIter.le.NIter.and.IterRelChange.gt.IterMinChange))
  #        TCov=Cov ! store covariance/Temperature matrix after last iteration
  #        TTso=Mean(TSonic)
  #        Cov=ICov ! apply corrections to initial covariance matrix/Temperature
  #        Mean(TSonic)=ITso
  #C
  #C Correct sonic temperature and all covariances with sonic temperature
  #C for humidity. This is half the Schotanus-correction. Side-wind
  #C correction is done at calibration time directly after reading raw data.
  #C
  #        IF (DoCorr(QCSonic)) THEN
  #         IF (Mean(SpecHum).NE.DUMMY) THEN
  #           CALL EC_C_Schot1(Mean(SpecHum),TTso,NMax,N,TCov,
  #     &      SonFactr,TSonFact)
  #           CALL EC_C_Schot2(SonFactr,TSonFact,Mean(TSonic),NMax,N,Cov)
  #           CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                    DumIndep, DumCindep)
  #         ELSE
  #           SonFactr=1.
  #           TSonFact=1.
  #         ENDIF
  #          IF (QSchot) THEN
  #            WRITE(OutF,*)
  #              CALL EC_G_ShwHead(OutF,
  #     &            'Correction factors for H2O-sensitivity of sonic')
  #            DO i=1,N
  #                WRITE(OutF,45) QName(i),SonFactr(i)
  #            ENDDO
  #   45       FORMAT('For (',a6,',T(son)) : ',F10.5)
  #            CALL EC_G_ShwHead(OutF,
  #     &                        'After H2O-correction for sonic : ')
  #            CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #          ENDIF
  #        ENDIF
  #C
  #C
  #C Perform correction for oxygen-sensitivity of hygrometer
  #C
  #C
  #        IF (DoCorr(QCO2)) THEN
  #          IF (WhichTemp .GT. 0) THEN
  #            CALL EC_C_Oxygen1(Mean(WhichTemp),NMax,N,TCov,P,
  #     &        CalHyg(QQType),WhichTemp,O2Factor)
  #            CALL EC_C_Oxygen2(O2Factor,NMax,N,Cov)
  #            CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                    DumIndep, DumCindep)
  #
  #            IF (QO2) THEN
  #              CALL EC_G_ShwHead(OutF,
  #     &          'Correction factors for O2-sensitivity of hygrometer')
  #              DO i=1,N
  #                WRITE(OutF,46) QName(i),O2Factor(i)
  #              ENDDO
  # 46           FORMAT('For (',a6,',RhoV or q) : ',F10.5)
  #              CALL EC_G_ShwHead(OutF,
  #     &             'After oxygen-correction for hygrometer : ')
  #              CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #            ENDIF
  #          ELSE
  #              WRITE(*,*) 'ERROR: can not perform O2 correction without ',
  #     &                   'a temperature'
  #          ENDIF
  #        ENDIF
  #C
  #C
  #C Perform correction for poor frequency response and large paths
  #C
  #C
  #
  #C
  #C Constants for integration routine in correction frequency response
  #C
  #        NSTA   = -5.0D0    ! [?] start frequency numerical integration
  #        NEND   = LOG10(0.5*ExpVar(QEFreq)) ! [?] end frequency numerical integration
  #        NumINT = 39        ! [1] number of intervals
  #        TAUV   = 0.0D0     ! [?] Low pass filter time constant
  #        TauD   = 0.0D0     ! [?] interval length for running mean
  #
  #        IF (DoCorr(QCFreq)) THEN
  #          IF (WhichTemp .GT. 0) THEN
  #            CALL EC_C_F01(Mean,TCov,NMax,N,WhichTemp,
  #     &           NSta,NEnd,NumInt,ExpVar(QEFreq),TauD,TauV,
  #     &           CalSonic,CalTherm,CalHyg,
  #     &           CalCO2, FrCor)
  #            CALL EC_C_F02(FrCor,NMax,N,ExpVar(QELLimit),
  #     &                    ExpVar(QEULimit),Cov,TolCov)
  #
  #            CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                    DumIndep, DumCindep)
  #            IF (QFreq) THEN
  #                CALL EC_G_ShwFrq(OutF,FrCor,NMax,N)
  #              WRITE(OutF,*) 'Factors accepted between ',
  #     &                       ExpVar(QELLimit),
  #     &                      ' and ',ExpVar(QEULimit)
  #              CALL EC_G_ShwHead(OutF, 'After frequency-correction : ')
  #              CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,NMax,N)
  #            ENDIF
  #          ELSE
  #              WRITE(*,*) 'ERROR: can not perform freq. response ',
  #     &                   ' correction without a temperature'
  #          ENDIF
  #        ENDIF
  #C
  #C       Store matrix values without iteration (in case of no convergence)
  #C
  #        IF (IITER.EQ.1) THEN
  #          BCov=Cov
  #        ENDIF
  #C
  #        IterRelChange=maxval(abs(Cov-TCov)/TCov)
  #        IITER=IITER+1
  #      ENDDO
  #C
  #C     in case of no convergence: restore matrix values without iteration
  #C
  #      IF (DoIterate) THEN
  #        Write (*,*) '[iterate]',iiter,' iterations'
  #      ENDIF
  #!       IF (DoIterate.AND.IITER.gt.NITER) THEN
  #!         Write (*,*) '[iterate] **** iteration didnt converge !'
  #!           Cov=BCov
  #!       ENDIF
  #C
  #C
  #C Calculate mean vertical velocity according to Webb
  #C
  #C
  #      WebVel = DUMMY
  #      IF (DoCorr(QCWebb)) THEN
  #         IF (WhichTemp .GT. 0) THEN
  #           CALL EC_C_Webb(Mean,NMax,Cov,P, WhichTemp, WebVel)
  #           CALL EC_G_Reset(Have_Cal, Mean, TolMean, Cov, TolCov,
  #     &                  DumIndep, DumCindep)
  #           IF (QWebb) THEN
  #               WRITE(OutF,*) 'Webb-velocity (vertical) = ',WebVel,' m/s'
  #             CALL EC_G_ShwHead(OutF, 'After addition of Webb-term: ')
  #             CALL EC_G_Show(OutF,Mean,TolMean,Cov,TolCov,
  #     &              NMax,N)
  #           ENDIF
  #         ELSE
  #           WRITE(*,*) 'ERROR: can not perform Webb correction',
  #     &                 ' without a temperature'
  #         ENDIF
  #      ENDIF
  #
  #      RETURN
  #      END
  #


# ----------------------------------------------------------------
#
def process_flux_interval(args):
  #
  # unpack arguments
  conf,interval=args
  #
  # get config values
  qcdetrend=ecconfig.get(conf,'DoDetrend',group='Par',kind='bool')
  qctilt= ecconfig.get(conf,'DoTilt' ,group='Par',kind='bool')
  qcyaw=  ecconfig.get(conf,'DoYaw'  ,group='Par',kind='bool')
  qcpitch=ecconfig.get(conf,'DoPitch',group='Par',kind='bool')
  qcroll= ecconfig.get(conf,'DoRoll' ,group='Par',kind='bool')
  qcpf=ecconfig.get(conf,'QCPF',group='Par',kind='bool')
  qcmean=ecconfig.get(conf,'DoCrMean',group='Par',kind='bool')
  qcerrfisi= ecconfig.get(conf,'DoErrFiSi' ,group='Par',kind='bool')
  #
  # print interval
  logging.debug('process {:s} -- {:s}'.format(
                 str(interval['begin']),str(interval['end'])))
  #
  # get the data
  rawsampl=ecdb.retrieve_df('work','uncal',
                       tbegin=interval['begin'],
                       tend=interval['end'])
  sample=ecdb.retrieve_df('work','cal',
                       tbegin=interval['begin'],
                       tend=interval['end'])
  logging.debug('got {:d} data'.format(len(sample.index)))
  #
  # rename columns to ec.var names
  logging.insane('got uncalibrated columns :'+', '.join(sample.columns))
  logging.insane('got   calibrated columns :'+', '.join(sample.columns))
  for x in ec.var:
    if x not in rawsampl.columns:
      rawsampl[x]=np.nan
      logging.insane('add empty column to uncalibrated data: {:s}'.format(x))
    if x not in sample.columns:
      sample[x]=np.nan
      logging.insane('add empty column to   calibrated data: {:s}'.format(x))

  # 
  # If planar fit tilt correction, 
  # try to get rotation matrix
  #
  #      IF (DoCorr(QCPF)) THEN
  if qcpf == True:
    #C Undo Yaw angle of planar fit untilt matrix
    #           CosGamma = COS(GAMMA*pi/180)
    #           SinGamma = SIN(GAMMA*pi/180)
    #           Yaw(1,1) = CosGamma
    #           Yaw(1,2) = SinGamma
    #           Yaw(1,3) = 0.D0
    #           Yaw(2,1) = -SinGamma
    #           Yaw(2,2) = CosGamma
    #           Yaw(2,3) = 0.D0
    #           Yaw(3,1) = 0.D0
    #           Yaw(3,2) = 0.D0
    #           Yaw(3,3) = 1.D0
    #	   CALL EC_M_InvM(Yaw,InvYaw)
    #	   CALL EC_M_MMul(InvYaw, Apf, Apf)
    Apf = pd.DataFrame.from_dict(
          [ [ interval['apf_{:0d}{:0d}'.format(i+1,j+1)] 
              for j in range(3) ] for i in range(3) ] )
    CosGamma = np.cos(interval['gamma']*ec.deg2rad)
    SinGamma = np.sin(interval['gamma']*ec.deg2rad)
    Yaw=pd.DataFrame([[ CosGamma, SinGamma, 0. ],
                       [-SinGamma, CosGamma, 0. ],
                       [       0.,       0., 1. ]])
      
    InvYaw=pd.DataFrame(np.linalg.pinv(Yaw.values), Yaw.columns, yaw.index)
    Apf=Yaw.dot(Apf)
    M=len(dat.index)
  else:                   
    #  ELSE
    #    M = 0
    M=0
  
  # ==== EC_G_Main ==== the original code calls the main
  #                      subroutine which is inlined after here

  #C
  #C Check whether we have the needed calibration info
  #C
  #  data are already calibrated
  #C
  #C Calibrate the raw samples for the second time, now correcting mean
  #C quantities of drift-sensitive apparatus using slow signals.
  #C
  #      IF (DoCorr(QCMean)) THEN
  if qcmean == True:
    #C
    #C Find the shift/drift in humidity of the krypton hygrometer
    #C
    #        CALL EC_M_Averag(Sample,NMax,N,MMax,M,Flag,
    #     &    Mean,TolMean,Cov,TolCov,MIndep,CIndep,Mok,Cok)
    #C mark variables as not present, if they conatain only invalid values
    #        DO j=1,N
    #          IF (MOK(j).EQ.0) THEN
    #            HAVE_CAL(j)=.FALSE.
    #          ENDIF
    #        ENDDO
    #        CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
    #     &                MIndep,  CIndep)
    #        IF (.NOT. Have_Cal(Humidity)) THEN
    #            Mean(Humidity) = Psychro
    #            MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
    #        ENDIF
    #        IF (DoPrint) THEN
    #           CALL EC_M_MinMax(Sample, NMax, N, MMax, M, Flag, MINS, MAXS)
    #           CALL EC_G_ShwMinMax(OutF, N, Mins, Maxs)
    #        ENDIF
    #
    #        CorMean(Humidity) = Psychro - Mean(Humidity)
    #        IF (DoPrint.AND.PCal) THEN
    #          WRITE(OutF,*)
    #          WRITE(OutF,*) 'Added to humidity : ',
    #     &       (Psychro - Mean(Humidity)),' [kg m^{-3}]'
    #          WRITE(OutF,*)
    #        ENDIF
    #
    #        DO i=1,M
    #          CALL Calibr(RawSampl(1,i),Channels,P,CorMean,
    #     &     CalSonic,CalTherm,CalHyg,CalCO2,
    #     &      BadTc,Sample(1,i),N,Flag(1,i),
    #     &      Have_Uncal, FirstDay, i)
    #        ENDDO
    #      ENDIF
    means,tolmean,covs,tolcov,mindep,cindep = averag(sample)
    cormean_humidity=interval['s_rhov'] - means['h2o'] # kg m^{-3}
    if np.isfinite( cormean_humidity ):
      sample['h2o'] = sample['h2o'] + cormean_humidity
      # repeat calibration to adjust humidity-dependent corrections
      sample=ecpack.calibrat(conf,rawsampl,interval['s_pp'],tref=interval['s_tc'])

    #C
    #C
    #C Estimate mean values, covariances and tolerances of both
    #C
    #C
    #      CALL EC_M_Averag(Sample,NMax,N,MMax,M,Flag,
    #     &                       Mean,TolMean,Cov,TolCov,MIndep,
    #     &                 CIndep,Mok,Cok)
    #C mark variables as not present, if they conatain only invalid values
    #      DO j=1,N
    #        IF (MOK(j).EQ.0) THEN
    #          HAVE_CAL(j)=.FALSE.
    #        ENDIF
    #      ENDDO
    #      CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
    #     &                MIndep,  CIndep)
    #C
    #C replace Mean(Humidity) by Psychro only if user requests DoCrMean = T
    #C
    #      IF (DoCorr(QCMean).AND..NOT. Have_Cal(Humidity)) THEN
    #        Mean(Humidity) = Psychro
    #        MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
    #      ENDIF
    means,tolmean,covs,tolcov,mindep,cindep = averag(sample)
    if not np.isfinite(means['h2o']):
      means['h2o'] = interval['s_rhov']

  #
  #C
  #C
  #C Subtract a linear trend from all quantities 
  #C and / or 
  #C do block detrending 
  #C
  #C
  #! QCPBlock = 1 hardcoded
  #      IF (DoCorr(QCDetrend) .OR. DoCorr(QCBlock)) THEN
  #! always true
  #        IF (DoCorr(QCDetrend)) THEN
  #           CALL EC_M_Detren(Sample,NMax,N,MMAx,M,Mean,Cov,RC)
  #        ENDIF
  #        IF (DoCorr(QCBlock)) THEN
  #! always true
  #           NBlock = INT(CorrPar(QCPBlock))
  #! always 1
  #           CALL EC_M_BlockDet(Sample,NMax,N,MMAx,M,Mean,NBlock, Flag)
  #! always sample - mean + mean -> does nothing
  #        ENDIF
  if qcdetrend == True:
    sample = ec.detrend(sample)
  #C
  #C
  #C Estimate mean values, covariances and tolerances of both
  #C for the detrended dataset
  #C
  #C
  #        CALL EC_M_Averag(Sample,NMax,N,MMax,M,Flag,
  #     &                         Mean,TolMean,Cov,TolCov,
  #     &                   MIndep,CIndep,Mok,Cok)
  #C replace Mean(Humidity) by Psychro only if user requests DoCrMean = T
  #        IF (DoCorr(QCMean).AND..NOT. Have_cal(Humidity)) THEN
  #          Mean(Humidity) = Psychro
  #          MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
  #        ENDIF
  #        CALL EC_M_MinMax(Sample, NMax, N, MMax, M, Flag, MINS, MAXS)
  #  #
  #      ENDIF
  means,tolmean,covs,tolcov,mindep,cindep = averag(sample)
  if qcmean == True and not np.isfinite(means['h2o']):
      means['h2o'] = interval['s_rhov']
  #
  #C
  #C Get the mean W before we do tilt correction
  #C
  #      QPhys(QPMEANW) = MEAN(W)
  #      dQPhys(QPMEANW) = TolMean(W)
#???  qphys['meanw']qpmeanw=means['uz']
#???  dqphys['meanw']qpmeanw=tolmean['uz']
  #C
  #C Correct mean values and covariances for all thinkable effects, first
  #C time only to get run-based tilt correction (if needed). But 
  #C before all that, the planar fit untilting needs to be applied.
  #C
  #C Do Planar fit tilt correction (only) here 
  #C
  qcpf=ecconfig.get(conf,'DoPF',group='Par',kind='bool')
  if qcpf == True:
    #      IF (DoCorr(QCPF)) THEN
    #C
    #C Tilt ALL samples
    #        DO i=1,M
    #          Speed(1) = Sample(U,i)
    #          Speed(2) = Sample(V,i)
    #          Speed(3) = Sample(W,i)
    #C
    #C         Speed(3) = Speed3) - WBias
    #
    #          CALL EC_M_MapVec(Apf,Speed,Dumout)
    #C
    #C Feed planarfit rotated sample back into Sample array
    #C
    #          Sample(U,i) = Dumout(1)
    #          Sample(V,i) = Dumout(2)
    #          Sample(W,i) = Dumout(3)          
    #        ENDDO
    #      ENDIF
    speed=sample[['ux','uy','uz']]
        #C SYNOPSIS
        #C     CALL EC_M_MapVec(a,x,y)
        #C FUNCTION
        #C     Calculates the image of "x" under the map "a"; y(i) = a(ij)x(j)
    dumout=Apf.dot(speed)
    sample[['ux','uy','uz']]=dumout
    #      CALL EC_M_Averag(Sample,NMax,N,MMax,M,Flag,
    #     &                       Mean,TolMean,Cov,TolCov,
    #     &                 MIndep,CIndep,Mok,Cok)
    #C mark variables as not present, if they conatain only invalid values
    #      DO j=1,N
    #        IF (MOK(j).EQ.0) THEN
    #          HAVE_CAL(j)=.FALSE.
    #        ENDIF
    #      ENDDO
    #      CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
    #     &                MIndep,  CIndep)
    #C replace Mean(Humidity) by Psychro only if user requests DoCrMean = T
    #      IF (DoCorr(QCMean).AND..NOT. Have_cal(Humidity)) THEN
    #          Mean(Humidity) = Psychro
    #          MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
    #      ENDIF
    means,tolmean,covs,tolcov,mindep,cindep = averag(sample)
    if qcmean == True and not np.isfinite(means['h2o']):
        means['h2o'] = interval['s_rhov']

  #      
  #C If 'classic' run-based tilt corrections are not done, 
  #C the first call to EC_C_Main is redundant and skipped), else
  #C this run is only done to establish the 'classic' rotation
  #C angles.
  #C disable iteration to save time
  #      AnyTilt = ((DoCorr(QCTilt).OR.DoCorr(QCYaw)) .OR.
  #     &           (DoCorr(QCPitch).OR.DoCorr(QCRoll)))
  #      IF (AnyTilt) THen
  #        CALL EC_C_Main(OutF,
  #     &          DoPrint,
  #     &    Mean,NMax,N,TolMean,
  #     &          Cov,TolCov,
  #     &    DoCorr, PCorr, ExpVar,
  #     &    DirYaw,
  #     &          DirPitch,
  #     &          DirRoll,
  #     &          SonFactr,
  #     &          O2Factor,
  #     &          CalSonic,CalTherm,CalHyg,
  #     &    CalCO2, FrCor,
  #     &          WebVel, P,Have_cal,.false.,Maxiter)
  #        CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
  #     &                MIndep,  CIndep)
  #      ENDIF
  AnyTilt = (qctilt or qcyaw or qcpitch or qcroll)
  if (AnyTilt):

    ## begin ==== EC_C_Main ==== 
    
#    speed=sample[['ux','uy','uz']]
    #      IF (DoCorr(QCTilt)) THEN
    #        CALL EC_C_T06(ExpVar(QEPreYaw),Yaw)
    #        CALL EC_C_T05(Mean,NMax,N,Cov,Yaw)
    #        CALL EC_C_T08(ExpVar(QEPrePitch),Pitch)
    #        CALL EC_C_T05(Mean,NMax,N,Cov,Pitch)
    #        CALL EC_C_T10(ExpVar(QEPreRoll),Roll)
    #        CALL EC_C_T05(Mean,NMax,N,Cov,Roll)
    if qctilt:
      PreYaw=ecconfig.get(conf,'PreYaw',group='Par',kind='float')
      Yaw=ecpack.tilt_matrix_yaw(PreYaw)
      Means,covs=ecpack.tilt_rot_mean(means,covs,Yaw)

      PrePitch=ecconfig.get(conf,'PrePitch',group='Par',kind='float')
      Pitch=ecpack.tilt_matrix_pitch(PrePitch)
      means,covs=ecpack.tilt_rot_mean(means,covs,Pitch)

      PreRoll=ecconfig.get(conf,'PreRoll',group='Par',kind='float')
      Roll=ecpack.tilt_matrix_roll(PreRoll)
      means,covs=ecpack.tilt_rot_mean(means,covs,Roll)

    #      IF (DoCorr(QCYaw)) THEN
    #        CALL EC_C_T07(Mean(U),Mean(V),DirYaw)
    #       CALL EC_C_T05(Mean,NMax,N,Cov,Yaw)
    if qcyaw:
      DirYaw=ecpack.tilt_mean_dir(means['ux'],means['uy'])
      Yaw=ecpack.tilt_matrix_yaw(DirYaw)
      means,covs=ecpack.tilt_rot_mean(means,covs,Yaw)
      
    #C
    #C
    #C Perform classic pitch-correction : Mean(W) --> 0
    #C
    #C
    #      IF (DoCorr(QCPitch)) THEN
    #        CALL EC_C_T09(Mean(U),Mean(W),DirPitch)
    #        CALL EC_C_T05(Mean,NMax,N,Cov,Pitch)
    if qcpitch:
      DirPitch=ecpack.tilt_vert(means['ux'],means['uw'])
      Pitch=ecpack.tilt_matrix_pitch(DirPitch)
      means,covs=ecpack.tilt_rot_mean(means,covs,Pitch)
      
    #C
    #C
    #C Perform classic roll-correction : Cov(W,V) --> 0
    #C
    #C
    #      IF (DoCorr(QCRoll)) THEN
    #        CALL EC_C_T11(Cov(V,V),Cov(V,W),Cov(W,W),DirRoll)
    #        CALL EC_C_T05(Mean,NMax,N,Cov,Roll)
    if qcroll:
      DirRoll=ecpack.tilt_mean_roll(covs['uy','uy'],
                                    covs['uy','uz'],
                                    covs['uz','uz'])
      Roll=ecpack.tilt_matrix_roll(DirRoll)
      means,covs=ecpack.tilt_rot_mean(means,covs,Roll)

    ## end ==== EC_C_Main ==== 
    
    #C
    #C If any transformation of coordinates was required (one of the options
    #C DoTilt, DoYaw, DoPitch or DoRoll was selected), then the numbers
    #C of independent samples of the respective quantities has to be
    #C re-estimated. It is not possible to "tilt the error-bars" on basis of
    #C the quantities which have been calculated until here.
    #C Therefore we return to the calibrated time series and
    #C make the transformations BEFORE averaging. Then averaging and corrections
    #C are repeated all over again.
    #C
    #C Estimate mean values, covariances and tolerances of both
    #C for the plnar fit untilted series
    #C
    #C
    #C
    #C Tilt ALL samples
    #C     
    #        DO i=1,M
    #          Speed(1) = Sample(U,i)
    #          Speed(2) = Sample(V,i)
    #          Speed(3) = Sample(W,i)
    #
    #          IF (DoCorr(QCTilt)) THEN
    #            CALL EC_C_T06(ExpVar(QEPreYaw),Yaw)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Yaw)
    
    #            CALL EC_C_T08(ExpVar(QEPrePitch),Pitch)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Pitch)
    #            CALL EC_C_T10(ExpVar(QEPreRoll),Roll)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Roll)
    if qctilt:
      Yaw=ecpack.tilt_matrix_yaw(PreYaw)
      sample=ecpack.tilt_rot_speed(sample,Yaw)

      Pitch=ecpack.tilt_matrix_pitch(PrePitch)
      sample=ecpack.tilt_rot_speed(sample,Pitch)

      Roll=ecpack.tilt_matrix_roll(PreRoll)
      sample=ecpack.tilt_rot_speed(sample,Roll)
    #
    #          IF (DoCorr(QCYaw)) THEN
    #            CALL EC_C_T06(DirYaw,Yaw)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Yaw)
    #          ENDIF
    #          IF (DoCorr(QCPitch)) THEN
    #            CALL EC_C_T08(DirPitch,Pitch)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Pitch)
    #          ENDIF
    #          IF (DoCorr(QCRoll)) THEN
    #            CALL EC_C_T10(DirRoll,Roll)
    #            CALL EC_C_T05(Speed,3,3,DumCov,Roll)
    #          ENDIF
    if qcyaw:
      Yaw=ecpack.tilt_matrix_yaw(DirYaw)
      sample=ecpack.tilt_rot_speed(sample,Yaw)
    if qcpitch:
      Pitch=ecpack.tilt_matrix_pitch(DirPitch)
      sample=ecpack.tilt_rot_speed(sample,Pitch)
    if qcroll:
      Roll=ecpack.tilt_matrix_roll(DirRoll)
      sample=ecpack.tilt_rot_speed(sample,Roll)
    #C
    #C Reestablish the averages and covariances in the correct frame of reference.
    #C
    #        CALL EC_M_Averag(Sample,NMax,N,MMax,M,Flag,
    #     &                         Mean,TolMean,Cov,TolCov,
    #     &                   MIndep,CIndep,Mok,Cok)
    #C mark variables as not present, if they conatain only invalid values
    #        DO j=1,N
    #          IF (MOK(j).EQ.0) THEN
    #            HAVE_CAL(j)=.FALSE.
    #          ENDIF
    #        ENDDO
    #        CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
    #     &                MIndep,  CIndep)
    #C replace Mean(Humidity) by Psychro only if user requests DoCrMean = T
    #        IF (DoCorr(QCMean).AND..NOT. Have_cal(Humidity)) THEN
    #          Mean(Humidity) = Psychro
    #          MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
    #        ENDIF
    means,tolmean,covs,tolcov,mindep,cindep = averag(sample)
    if qcmean == True and not np.isfinite(means['h2o']):
        means['h2o'] = interval['s_rhov']

  #C
  #C Perform all necessary corrections on the mean values and (co-)variances.
  #C This is the real thing (irrespective of tilt correction)
  #C
  #      CALL EC_C_Main(OutF,
  #     &          DoPrint,
  #     &          Mean,NMax,N,TolMean,
  #     &          Cov,TolCov,
  #     &    DumCorr, PDumCorr, ExpVar,
  #     &          DirYaw,
  #     &          DirPitch,
  #     &          DirRoll,
  #     &          SonFactr,
  #     &          O2Factor,
  #     &          CalSonic,CalTherm,CalHyg,CalCO2,FrCor,
  #     &          WebVel, P, Have_cal,
  #     &          DoCorr(QCIterate),MaxIter)
  #      CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
  #     &                MIndep,  CIndep)
  means,tolmean,covs,tolcov=cmain(conf,means,tolmean,covs,tolcov)
  #C Re-establish the mean humidity signal if needed
  #C replace Mean(Humidity) by Psychro only if user requests DoCrMean = T
  #      IF (DoCorr(QCMean).AND..NOT. Have_cal(Humidity)) THEN
  #          Mean(Humidity) = Psychro
  #          MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
  #      ENDIF
  if qcmean == True and not np.isfinite(means['h2o']):
      means['h2o'] = interval['s_rhov']
  #C      
  #C Calculate alternate error of covariances after Finkestein&Sims
  #      IF (DoCorr(QCErrFiSi)) THEN
  #        CALL EC_Ph_ErrFiSi(Sample,NMax,N,MMax,M,Flag,TolCov)
  #        TolCov=2.D00*TolCov
  #        CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
  #     &                MIndep,  CIndep)
  #      ENDIF
  if (qcerrfisi):
    tolcov=errfisi(conf,means,sample)
  #C
  #C
  #C
  #C Calculate fluxes from processed mean values and covariances.
  #C
  #C
  #C The 180 degrees is to trick ec_Ph_Flux
  #C
  #      IF (.NOT. DoCorr(QCYaw)) THEN
  #         DirYaw = 180D0
  #      ELSE
  #         DirYaw = DirYaw + 180D0
  #      ENDIF
  #
  #      CALL EC_Ph_Flux(Mean,NMax,Cov,TolMean,TolCov,p,BadTc,
  #     &                QPhys, dQPhys, WebVel, DirYaw)
  #      
  #      CALL EC_G_Reset(Have_cal, Mean, TolMean, Cov, TolCov, 
  #     &                MIndep,  CIndep)
  #C Re-establish the mean humidity signal if needed
  #      IF (DoCorr(QCMean).AND..NOT. Have_cal(Humidity)) THEN
  #          Mean(Humidity) = Psychro
  #          MEAN(SpecHum) = EC_Ph_Q(Mean(Humidity), Mean(WhichTemp), P)
  #      ENDIF
  #
  #C Determine min and max of calibrated signal
  #      CALL EC_M_MinMax(Sample, NMax, N, MMax, M, Flag, MINS, MAXS)
  #
  #      RETURN
  #      END

  return interval
 

# ----------------------------------------------------------------
#
def process_flux(conf,intervals):
  logging.debug('start processing fluxes')
  #
  # add colums for quality measures
  #
#  for v in ec.metvar:
#    for q in ec.qmn:
#      nam='_'.join([ec.val[v],q])
#      intervals[nam]=np.nan
  #
  # define number of threads
  #
  nproc=conf['nproc']
  logging.info('starting {:d} parallel processes'.format(nproc))
  if nproc==0:
    pool = Pool()
  elif nproc>1:
    pool = Pool(nproc)
  #
  # pack arguments and run thread(s)
  #  
  args=[(conf,x) for x in intervals.to_dict(orient='rows')]
  if nproc == 1:
    #
    # execute serial
    results=[]
    for a in args:
      result=process_flux_interval(a)
      results.append(result)
  else:
    #
    # execute parallel
    results = pool.map(process_flux_interval,args)
  #
  # convert results into dataframe
  intervals_out = pd.DataFrame.from_records(results)
  
  logging.debug('done processing fluxes')
  return intervals_out

