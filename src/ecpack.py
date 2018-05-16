# -*- coding: utf-8 -*-
"""
Created on Thu Apr 12 16:57:17 2018

@author: druee
"""

import pandas as pd
import numpy as np
from scipy import stats
import itertools
import logging

import ecconfig 
import ecutils as ec

## ----------------------------------------------------------------
#
#  main routine
#  
def calibrat(conf,dat,pres,cormean={x:0. for x in ec.var},badtc=False,tref=np.nan):
  #C Input : raw : Raw, uncalibrated sample from file
  # create copy so we can modify it without altering the 
  # funtion parameter value (dat)
  # in EC-Pack a second field (error) contains a mask
  # that marks invalid data, here we set values is raw to np.nan,
  # instead
  raw=dat.copy()
  #C         pres        : Atmospheric pressure [Pa]
  #C         cormean  : REAL*8(N) : Correction terms for calibrated quantities
  #C                    especially implemented to allow for correction of
  #C                    signal of dirty krypton hygrometer with psychrometer
  #C         CalSonic : Calibration array REAL*8(NQQ) of the anemometer
  #C         CalTherm : Calibration array REAL*8(NQQ) of the thermometer
  #C         CalHyg   : Calibration array REAL*8(NQQ) of the hygrometer
  #C         CalCO2   : Calibration array REAL*8(NQQ) of the CO2-sensor
  #C         badtc    : Flag for bad thermocouple
  #C         N        : number of uncalibrated variables in sample
  #C         Have_Uncal: flag whether we have a certain uncalibrated variable
  #C         SampNum  : Sample number (needed to make fake time column)
  #C OutPut: Sample: Calibrated sample
  # defaults to input values (i.e. no calubration needed)
  sample=raw.copy()

  ## --------------------------------------------------------------
  #  calibrate the sonic anemometer

  # get type of anemometer
  SonicType=code_ap(ecconfig.get(conf,'QQType',group='SonCal',kind='int'))

  #C
  #C If this is a wind tunnel calibrated sonic,
  #C we can apply the KNMI calibrations
  #C
  #         IF (CalSonic(QQType) .EQ. ApSon3Dcal) THEN
  #            WDum = Sample(W)
  #            CALL EC_C_Scal(CalSonic,
  #     &                  UDUM, VDUM, WDum,
  #     &                  ERROR(U), ERROR(V), ERROR(W))
  #            Sample(W) = WDum
  #         ENDIF
  if SonicType=='ApSon3Dcal':
    res=scal(conf,raw)
    for c in res.columns:
      sample[c]=res[c].copy()
    del(res)
 
  #         IF (Have_Uncal(QUDiagnost)) THEN
  #            DIAG_WORD = INT(RawSampl(QUDiagnost)/4096)
  #            IF ((Error(U).OR.Error(V).OR.Error(W)).OR.
  #     &          (DIAG_WORD.NE.0.D0)) THEN
  #               Error(U) = (.TRUE.)
  #               Error(V) = (.TRUE.)
  #               Error(W) = (.TRUE.)
  #               Error(TSonic) = (.TRUE.)               
  #            ENDIF
  DIAG_WORD = np.trunc(raw['diag_csat']/4096)

  #
  # evaluate diagnostic variable
  #
  #C This is the construction when we have a diagnostic variable
  for i in raw.index:
    if not np.isnan(DIAG_WORD[i]):
      if DIAG_WORD[i] != 0:
        raw.ix[i,'ux']=np.nan
        raw.ix[i,'uy']=np.nan
        raw.ix[i,'uz']=np.nan
        raw.ix[i,'ts']=np.nan
    else:
      #C This is the construction when we do not have a diagnostic variable
      #   IF ((Error(U).OR.Error(V)).OR.Error(W)) THEN
      #     Error(U) = (.TRUE.)
      #     Error(V) = (.TRUE.)
      #     Error(W) = (.TRUE.)
      #   ENDIF
      if ( raw.ix[i,'ux'].isnull() or 
           raw.ix[i,'uy'].isnull() or
           raw.ix[i,'uz'].isnull() ):
        raw.ix[i,'ux']=np.nan
        raw.ix[i,'uy']=np.nan
        raw.ix[i,'uz']=np.nan
#???     raw.ix[i,'ts']=np.nan

  #  IF (.NOT.((Error(U).OR.Error(V)).OR.Error(W))) THEN
  # statement moved into each of the following block
#      if not ( raw.ix[i,'ux'].isnull() or 
#               raw.ix[i,'uy'].isnull() or
#               raw.ix[i,'uz'].isnull() ):
#
  #C
  #C Rotate velocity according to angle of setups north relative real north
  #C Rotation angle as given in calibration file should be taken negative
  #C
  #C Sonic takes flow that blows into the sonic as positive. To get
  #C the wind speed with wind to north as positive substract 180 degrees:
  #C 
  #C Generic sonic
  #C
  #           IF (CalSonic(QQType) .EQ. ApGenericSonic) THEN
  if  SonicType=='ApGenericSonic':      
    #C CalSonic(QQExt8) contains handedness: > 0: righthanded, < 0 left handed
    #C CalSonic(QQExt9) contains extra rotation (in degrees)
    #C 
    #               IF (CalSonic(QQExt8) .GE. 0) THEN
    #                      SonDir=-1
    #               ELSE 
    #                      SonDir=1
    #               ENDIF
    SonDir= -1. * np.sign(ecconfig.get(conf,'QQExt8', group='SonCal',kind='int'))
    #
    # rotate by QQYaw:
    #               Hook = PI*(-CalSonic(QQYaw)+180)/180.D0
    #               Sample(U) =  COS(Hook)*UDum + SIN(Hook)*(SonDir*VDum)
    #               Sample(V) = -SIN(Hook)*UDum + COS(Hook)*(SonDir*VDum)
    Hook =(-ecconfig.get(conf,'QQYaw',group='SonCal',kid='float')+180.)*ec.deg2rad
    sample['ux'] =  np.cos(Hook)*raw['ux'] +  np.sin(Hook)*SonDir*raw['uy']
    sample['uy'] = -np.sin(Hook)*raw['ux'] +  np.cos(Hook)*SonDir*raw['uy']
    del (Hook)
    #
    #               Hook = CalSonic(QQExt9) * PI/180.D0
    #               UDum  =  Sample(U) ! U [m/s]
    #               VDum  =  Sample(V) ! V [m/s]
    #               Sample(U) =  COS(Hook)*UDum + SIN(Hook)*VDum
    #               Sample(V) = -SIN(Hook)*UDum + COS(Hook)*VDum
    Hook = ecconfig.get(conf,'QQExt9', group='SonCal',kind='float') * ec.deg2rad
    UDum = sample['ux']
    VDum = sample['uy']
    sample['ux'] =  np.cos(Hook)*UDum +  np.sin(Hook)*VDum
    sample['uy'] = -np.sin(Hook)*UDum +  np.cos(Hook)*VDum
    del (Hook,UDum,VDum)
  else:
    #C
    #C Apparently V is defined other way around (explains -VDum)
    #C
    #              Hook = PI*(-CalSonic(QQYaw)+180)/180.D0
    #              Sample(U) =  COS(Hook)*UDum + SIN(Hook)*(-VDum)
    #              Sample(V) = -SIN(Hook)*UDum + COS(Hook)*(-VDum)
    Hook =(-ecconfig.get(conf,'QQYaw',group='SonCal',kind='float')+180.)*ec.deg2rad
    sample['ux'] =  np.cos(Hook)*raw['ux'] +  np.sin(Hook)*(-raw['uy'])
    sample['uy'] = -np.sin(Hook)*raw['ux'] +  np.cos(Hook)*(-raw['uy'])
    del (Hook)
    #C
    #C Kaijos have different coordinate system: extra 90 degree rotation
    #C
    #              IF ((CalSonic(QQType) .EQ. ApKaijoTR90) .OR.
    #     &            (CalSonic(QQType) .EQ. ApKaijoTR61)) THEN
    #                  Hook = -90.D0 * PI/180.D0
    #                  UDum  =  Sample(U) ! U [m/s]
    #                  VDum  =  Sample(V) ! V [m/s]
    #                  Sample(U) =  COS(Hook)*UDum + SIN(Hook)*VDum
    #                  Sample(V) = -SIN(Hook)*UDum + COS(Hook)*VDum
    if SonicType in ['ApKaijoTR90', 'ApKaijoTR61']:
      
      
      Hook = -90. * ec.deg2rad
      UDum = sample['ux'] # u (m/s)
      VDum = sample['uy'] # v (m/s)
      sample['ux'] =  np.cos(Hook)*UDum +  np.sin(Hook)*VDum
      sample['uy'] = -np.sin(Hook)*UDum +  np.cos(Hook)*VDum
      del (Hook,UDum,VDum)
        
  #C Take care that we have a sonic temperature (either directly, or
  #C from the sonic speed of sound
  #           IF (Have_Uncal(QUTSonic)) THEN
  #             Sample(TSonic) = RawSampl(QUTSonic) + Kelvin
  #           ELSE IF (Have_Uncal(QUSSpeed)) THEN
  #             Sample(TSonic) = EC_Ph_SS2Ts(RawSampl(QUSSpeed))
  #           ENDIF
  raw['ts'] = raw['ts'] + ec.Kelvin
  #C
  #C Here the Schotanus et al. correction for sensitivity of the sonic for
  #C lateral velocity is applied directly to the raw data. This is only
  #C half of the Schotanus-correction. Humidity-correction comes later.
  #C
  #C Only in the spring of 2004 we found out that CSAT3 does this side-wind
  #C correction online (see CSAT  manual, page 1, section 2, 3rd sentence).
  #           IF (CalSonic(QQType) .EQ. ApGillSolent) THEN
  #           Sample(TSonic) = Sample(TSonic) +
  #     &         ((3./4.)*(Sample(U)**2 + Sample(V)**2) +
  #     &          (1./2.)* Sample(W)**2
  #     &         )/GammaR
  #           ELSE IF (CalSonic(QQType) .EQ. ApGenericSonic) THEN
  #           Sample(TSonic) = Sample(TSonic) +
  #     &         (CalSonic(QQExt5)*Sample(U)**2 + CalSonic(QQExt6)*Sample(V)**2 +
  #     &          CalSonic(QQExt7)*Sample(W)**2
  #     &         )/GammaR
  #           ELSE IF (CalSonic(QQType) .NE. ApCSATsonic) THEN
  #             Sample(TSonic) = Sample(TSonic)
  #     &         + (Sample(U)**2 + Sample(V)**2)/GammaR
  #           ENDIF
  if SonicType == 'ApGillSolent':
    sample['ts'] = ( raw['ts'] +
                     ((3./4.)*(sample['ux']**2 + sample['uy']**2) +
                      (1./2.)* sample['uz']**2
                     )/ec.GammaR )
  elif SonicType == 'ApGenericSonic':
    sample['ts'] = ( raw['ts'] +
                    ( ecconfig.get(conf,'QQExt5',group='SonCal',kid='float')*sample['ux']**2 + 
                      ecconfig.get(conf,'QQExt6',group='SonCal',kid='float')*sample['uy']**2 +
                      ecconfig.get(conf,'QQExt7',group='SonCal',kid='float')*sample['uw']**2
                    )/ec.GammaR )
  elif SonicType != 'ApCSATsonic':
    sample['ts'] = ( raw['ts'] +
                     (sample['ux']**2 + sample['uy']**2)/ec.GammaR )
  else:
    sample['ts'] = raw['ts']
  
  sample['ts'] = sample['ts'] + cormean['ts']
  #
  # EC-Pack makes all values invalid, if any wind is invalid  
  for i in sample.index:
    if ( np.isnan(raw.ix[i,'ux']) or 
         np.isnan(raw.ix[i,'uy']) or
         np.isnan(raw.ix[i,'uz']) ):
      sample.ix[i,'ux'] = np.nan
      sample.ix[i,'uy'] = np.nan
      sample.ix[i,'uz'] = np.nan
      sample.ix[i,'ts'] = np.nan


  ## --------------------------------------------------------------
  #  Calibrate thermocouple

  function_type=ecconfig.get(conf,'QQFunc',group='CoupCal')
  if function_type == 1 and not tref.isnull():
    logging.insane('Tcoup function type 1 (NormPoly)')
    #C
    #C This is calibration according to Campbells P14 instruction
    #C      T =  Calibration(voltage +
    #C                       inverse calibration(reference temperature))
    #C Reference temperature is supposed to be in Celcius !!
    #C
    #            DO i=0,NINT(CalTherm(QQOrder))
    #              c(i) = CalTherm(QQC0+i)
    #            ENDDO
    #            Dum = RawSampl(QUTref) 
    #            Error(TCouple) =
    #     &           ((DUM .GT.(MaxT))
    #     &             .OR. (DUM .LT.(MinT)))
    #            IF (.NOT. Error(TCouple)) THEN
    #               UPLIMIT = (DUM + 3.0D0 - CalTherm(QQC0))/CalTherm(QQC1)
    #               DNLIMIT = (DUM - 3.0D0 - CalTherm(QQC0))/CalTherm(QQC1)
    #               ESTIM = (Dum - CalTherm(QQC0))/CalTherm(QQC1)
    #               RELERROR = 1D-4
    #               ABSERROR = 0.001D0/CalTherm(QQC1)
    #               DUMORDER = NINT(CalTherm(QQOrder))
    #               DUMTYP = NINT(CalTherm(QQFunc))
    #               CALL DFZERO(DUMFUNC, DNLIMIT, UPLIMIT, ESTIM, RELERROR,
    #     &                    ABSERROR, IFLG)
    #               IF (IFLG .GT. 3) THEN
    #	                ERROR(TCouple) = .TRUE.
    #	            ENDIF
         
    #               Sample(Tcouple) = Kelvin +
    #     &             EC_M_BaseF(DNLIMIT + RawSampl(QUTcouple),
    #     &              NINT(CalTherm(QQFunc)),
    #     &              NINT(CalTherm(QQOrder)),c)
    Order=ecconfig.get(conf,'QQOrder',group='CoupCal')
    QQC = [ ecconfig.get(conf,'QQC{:1d}'.format(x),group='CoupCal') for x in range(6) ]
    for i in sample.index:
      # copy coefs
      polyeq=QQC
      # setup polynomial equation tref = qqc_i*x^i as 0 = Poly()
      polyeq[0] = polyeq[0] - tref
      # calculate linear approximation
      estim = polyeq[0]/polyeq[1]
      # solve eqn
      roots = np.roots(polyeq[0:Order])
      # discard complex solutions
      realr = roots[~np.iscomplex(roots)]
      # if the are real solutions choose most probable one
      if len(realr) > 0:
        invref=ec.find_nearest(realr,estim)
        sample.ix[i,'Tcouple']=np.polyval(QQC, raw.ix[i,'Tcouple'] + invref) + ec.Kelvin
      else:
        sample.ix[i,'Tcouple']=np.nan
        
  elif function_type == 2 and not tref.isnull():
    logging.critical('Tcoup function type 2 (LogPoly) not implemented')
    raise ValueError
    
  else:      
    logging.insane('Tcoup function type 0 (None) or no reference temperature')
    #C
    #C Suppose that sample is already temperature (now in Kelvin, Sept. 18, 2002!)
    #C
    #             Sample(TCouple) = RawSampl(QUTCouple) + Kelvin
    sample['tcoup']=raw['tcoup'] + ec.Kelvin

  sample['tcoup'] = sample['tcoup'] + cormean['tcoup']


  ## --------------------------------------------------------------
  #  Calibrate hygrometer

  #C
  #C Add an optional correction to the krypton's humidity to compensate for
  #C drift in the hygrometer (e.g. dirt). Compensation may be provided by
  #C the difference between the mean humidity by a (slow) psychrometer's
  #C output and the mean of the humidity estimated by the hygrometer.
  #C
  #C Note that cormean is set ec_gene and is only non-zero if DoCrmean flag has been
  #C set (which only happens on the second call to calibrat, and is only implemented
  #C for hygrometers (and CO2), not necessarily only Kryptons (during BLLAST (2011) we found
  #C out that LiCor 7500 can also have short term drift problems.
  #C
  #      IF (HAVE_UNCAL(QUHumidity)) THEN
  #         Dum = RawSampl(QUHumidity)
  #         IF (Dum .GE. Epsilon) THEN
  # ??? why this epsison thing?
  #            DO i=0,NINT(CalHyg(QQOrder))
  #              c(i) = CalHyg(QQC0+i)
  #            ENDDO
  function_type=ecconfig.get(conf,'QQFunc',group='HygCal')
  if function_type == 1:
    logging.insane('h2o function type 1 (NormPoly)')
    Order=ecconfig.get(conf,'QQOrder',group='HygCal')
    QQC = [ ecconfig.get(conf,'QQC{:1d}'.format(x),group='HygCal') for x in range(6) ]
    #            Sample(Humidity) = cormean(Humidity) +
    #     &         EC_M_BaseF(Dum,NINT(CalHyg(QQFunc)),
    #     &           NINT(CalHyg(QQOrder)),c)
    sample['h2o'] = cormean['h2o'] + np.polyval(QQC, raw.ix[i,'h2o'])
  elif function_type == 2:
    logging.critical('h2o function type 2 (LogPoly) not implemented')
    raise ValueError
    
  else:      
    logging.insane('h2o function type 0 (None) or no reference temperature')
    sample['h2o']=raw['h2o']
  #C
  #C Calculate specific humidity associated with this absolute humidity
  #C
  #            IF (.NOT.Error(Humidity)) THEN
  #              IF (.NOT.BadTc) THEN
  #                IF (.NOT.Error(TCouple)) THEN
  #                  Sample(SpecHum)=EC_PH_Q(Sample(Humidity),
  #     &                                Sample(TCouple),P)
  #                ELSE IF (.NOT.Error(TSonic)) THEN
  #                  TsCorr = EC_C_Schot3(Sample(TSonic),
  #     &                                Sample(Humidity), P)
  #                  Sample(SpecHum)=EC_PH_Q(Sample(Humidity),
  #     &                                TsCorr,P)
  #                ELSE
  #                  Error(SpecHum) = (.TRUE.)
  #                ENDIF
  #              ELSE
  #                IF (.NOT.Error(TSonic)) THEN
  #                  TsCorr = EC_C_Schot3(Sample(TSonic),
  #     &                                Sample(Humidity), P)
  #                  Sample(SpecHum)=EC_PH_Q(Sample(Humidity),
  #     &                                TsCorr,P)
  #                ELSE
  #                  Error(SpecHum) = (.TRUE.)
  #                ENDIF
  #              ENDIF
  if not badtc == True and not np.all(np.isnan(sample['tcoup'])):
    sample['q'] = sample.apply(lambda x,p=pres: ec.spechum(x['h2o'],x['tcoup'],p),axis=1)
  else:
    sample['TsCorr'] = sample.apply(lambda x: schotanus3(x['ts'],x['h2o'],pres),axis=1) 
    sample['q'] = sample.apply(lambda x,p=pres: ec.spechum(x['h2o'],x['TsCorr'],p),axis=1)
    sample=sample.drop(['TsCorr'],axis=1) 

  ## --------------------------------------------------------------
  #  Calibrate  CO2 sample
  #C
  #      IF (HAVE_UNCAL(QUCO2)) THEN
  #         DO i=0,INT(CalCO2(QQOrder))
  #              c(i) = CalCO2(QQC0+i)
  #         ENDDO
  #	 Sample(CO2) = CorMean(CO2) + 
  #     &         EC_M_BaseF(RawSampl(QUCO2),NINT(CalCO2(QQFunc)),
  #     &           NINT(CalCO2(QQOrder)),c)
  #         Error(CO2) = ((Sample(CO2).GT.MaxRhoCO2)
  #     &          .OR. (Sample(CO2).LT.MinRhoCO2))
  function_type=ecconfig.get(conf,'QQFunc',group='Co2Cal')
  if function_type == 1:
    logging.insane('co2 function type 1 (NormPoly)')
    Order=ecconfig.get(conf,'QQOrder',group='Co2Cal')
    QQC = [ ecconfig.get(conf,'QQC{:1d}'.format(x),group='Co2Cal') for x in range(6) ]
    #            Sample(Humidity) = CorMean(Humidity) +
    #     &         EC_M_BaseF(Dum,NINT(CalHyg(QQFunc)),
    #     &           NINT(CalHyg(QQOrder)),c)
    sample['co2'] = cormean['co2'] + np.polyval(QQC, raw.ix[i,'co2'])
  elif function_type == 2:
    logging.critical('co2 function type 2 (LogPoly) not implemented')
    raise ValueError
    
  else:      
    logging.insane('co2 function type 0 (None) or no reference temperature')
    sample['co2']=raw['h2o']
  #C
  #C Calculate specific CO2 associated with this absolute CO2 concentration
  #C
  #         IF (.NOT.Error(CO2)) THEN
  #              IF (.NOT.BadTc) THEN
  #                IF (.NOT.Error(TCouple) .AND.
  #     &              .NOT.Error(Humidity)) THEN
  #                  Sample(SpecCO2)=EC_PH_QCO2(
  #     &                                Sample(CO2),
  #     &                                Sample(Humidity),
  #     &                                Sample(TCouple),P)
  #                ELSE IF (.NOT.Error(TSonic) .AND.
  #     &                   .NOT.Error(Humidity)) THEN
  #                  TsCorr = EC_C_Schot3(Sample(TSonic),
  #     &                                Sample(Humidity), P)
  #                  Sample(SpecCO2)=EC_PH_QCO2(
  #     &                                Sample(CO2),
  #     &                                Sample(Humidity),
  #     &                                TsCorr,P)
  #                  Error(SpecCO2) = .FALSE.
  #                ELSE
  #                  Error(SpecCO2) = (.TRUE.)
  #                ENDIF
  #              ELSE
  #                IF (.NOT.Error(TSonic) .AND.
  #     &              .NOT.Error(Humidity)) THEN
  #                  TsCorr = EC_C_Schot3(Sample(TSonic),
  #     &                                Sample(Humidity), P)
  #                  Sample(SpecCO2)=EC_PH_QCO2(
  #     &                                Sample(CO2),
  #     &                                Sample(Humidity),
  #     &                                TsCorr,P)
  #                  Error(SpecCO2) = .FALSE.
  #                ELSE
  #                  Error(SpecCO2) = (.TRUE.)
  #                ENDIF
  #              ENDIF
  #         ENDIF
  if not badtc == True and not np.all(np.isnan(sample['tcoup'])):
#    sample['qco2']=ec.specco2(sample['co2'],sample['h2o'],sample['tcoup'],pres)
    sample['qco2']=sample.apply(lambda x: ec.specco2(x['co2'],x['h2o'],x['tcoup'],pres),axis=1)
  else:
    sample['TsCorr'] = sample.apply(lambda x: schotanus3(x['ts'],x['h2o'],pres),axis=1) 
    sample['qco2']=sample.apply(lambda x: ec.specco2(x['co2'],x['h2o'],x['TsCorr'],pres),axis=1)
    sample=sample.drop(['TsCorr'],axis=1) 

  return sample



## ----------------------------------------------------------------
#
#  apply gain and offset given in device calibration (e.g. for unit conversion)
#C At reading time all channels are corrected by mapping:
#C                x --> (x/Gain) + Offset
#  
def convert(conf,dat):
  Delay ={x:0. for x in ec.metvar}
  Gain  ={x:1. for x in ec.metvar}
  Offset={x:0. for x in ec.metvar}
  

  #      Delay(QUU)        = NINT(CalSonic(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUV)        = NINT(CalSonic(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUW)        = NINT(CalSonic(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUHumidity) = NINT(CalHyg(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUTcouple)  = NINT(CalTherm(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUTsonic)   = NINT(CalSonic(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  #      Delay(QUCO2)      = NINT(CalCO2(QQDelay)*
  #     &                         0.001D0*ExpVar(QEFreq))
  Delay['ux']    = ecconfig.get(conf,'QQDelay',group='SonCal',kind='float')
  Delay['uy']    = ecconfig.get(conf,'QQDelay',group='SonCal',kind='float')
  Delay['uz']    = ecconfig.get(conf,'QQDelay',group='SonCal',kind='float')
  Delay['ts']    = ecconfig.get(conf,'QQDelay',group='SonCal',kind='float')
  Delay['h2o']   = ecconfig.get(conf,'QQDelay',group='HygCal',kind='float')
  Delay['co2']   = ecconfig.get(conf,'QQDelay',group='Co2Cal',kind='float')
  Delay['tcoup'] = ecconfig.get(conf,'QQDelay',group='CoupCal',kind='float')
  # convert delay from miliseconds to number-of-records
  QEFreq = ecconfig.get(conf,'PFreq',group='Par',kind='float')
  Delay={ k:round(v*float(QEFreq)*0.001) for k,v in Delay.items() } 

  #      Gain(QUU)        = CalSonic(QQGain)
  #      Gain(QUV)        = CalSonic(QQGain)
  #      Gain(QUW)        = CalSonic(QQGain)
  #      Gain(QUHumidity) = CalHyg(QQGain)
  #      Gain(QUTcouple)  = CalTherm(QQGain)
  #      Gain(QUTsonic)   = CalSonic(QQGain)
  #      Gain(QUCO2)      = CalCO2(QQGain)
  #
  #      Offset(QUU)        = CalSonic(QQOffset)
  #      Offset(QUV)        = CalSonic(QQOffset)
  #      Offset(QUW)        = CalSonic(QQOffset)
  #      Offset(QUHumidity) = CalHyg(QQOffset)
  #      Offset(QUTcouple)  = CalTherm(QQOffset)
  #      Offset(QUTsonic)   = CalSonic(QQOffset)
  #      Offset(QUCO2)      = CalCO2(QQOffset)
  Gain['ux']    = ecconfig.get(conf,'QQGain',group='SonCal',kind='float')
  Gain['uy']    = ecconfig.get(conf,'QQGain',group='SonCal',kind='float')
  Gain['uz']    = ecconfig.get(conf,'QQGain',group='SonCal',kind='float')
  Gain['ts']    = ecconfig.get(conf,'QQGain',group='SonCal',kind='float')
  Gain['h2o']   = ecconfig.get(conf,'QQGain',group='HygCal',kind='float')
  Gain['co2']   = ecconfig.get(conf,'QQGain',group='Co2Cal',kind='float')
  Gain['tcoup'] = ecconfig.get(conf,'QQGain',group='CoupCal',kind='float')

  Offset['ux']    = ecconfig.get(conf,'QQOffset',group='SonCal',kind='float')
  Offset['uy']    = ecconfig.get(conf,'QQOffset',group='SonCal',kind='float')
  Offset['uz']    = ecconfig.get(conf,'QQOffset',group='SonCal',kind='float')
  Offset['ts']    = ecconfig.get(conf,'QQOffset',group='SonCal',kind='float')
  Offset['h2o']   = ecconfig.get(conf,'QQOffset',group='HygCal',kind='float')
  Offset['co2']   = ecconfig.get(conf,'QQOffset',group='Co2Cal',kind='float')
  Offset['tcoup'] = ecconfig.get(conf,'QQOffset',group='CoupCal',kind='float')

  for c in ec.metvar:
    dat[c] = dat.apply(lambda x: x[c]/Gain[c] + Offset[c], axis=1 ).shift(Delay[c])

  return dat

#-----------------------------------------------------------------------
#
# Construct a linearly detrended dataset from a given dataset
# but do NOT remove mean (!)
# Inputs
#      x    : pandas DataFrame or Series with samples
# Returns
#      o    : pandas DataFrame or Series with detrended columns
def detrend(x):
  if isinstance(x,pd.DataFrame):
    # normal input
    pass
  elif isinstance(x,pd.Series):
    # convert Series in one-column DataFrame
    x=pd.DataFrame(x)
  else:
    logging.error('argument must be pandas DataFrame or Series')
    raise TypeError
  #  use linear regression of non-nan values to eliminate trend
  #data=signal.detrend(dat[v],type='linear')
  #  does not cope with nan values. 
  #  workaroud: use linear regresion ans sbstract ist
  #  https://stackoverflow.com/a/44782130
  o=x.copy()  
  for c in x.columns:
    ok = np.array( ~ np.isnan(x[c]) )
    nr = pd.Series(range(len(x.index)))
    m, b, r_val, p_val, std_err = stats.linregress(nr[ok],x[c][ok])
    o[c] = ( x[c] - (m*nr + b) ) + x[c].mean(skipna=True)
    
  # if there's only one column, return a Series
  if len(o.columns)==1:
    o=o[o.columns[0]]
    
  return o

  #      SUBROUTINE EC_C_F01(Mean,Cov,NMax,NSize,WhichTemp,
  #     &  NSta,NEnd,NumInt,NS,TauD,TauV,CalSonic,CalTherm,CalHyg,
  #     &  CalCO2,WXT)
  #C     ****f* ec_corr.f/EC_C_F01
  #C NAME
  #C     EC_C_F01
  #C SYNOPSIS
  #C     CALL EC_C_F01(Mean, Cov, NMax, NSize, WhichTemp,
  #C                   NSta, NEnd, NumInt, NS, TauD, TauV, CalSonic,
  #C                   CalTherm, CalHyg, CalCO2,WXT)
  #C FUNCTION
  #C     Calculate frequency response corrections for sensor response, path
  #C     length averaging, sensor separation, signal processing and dampening
  #C     of fluctuations in a tube. Based on publications in SEE ALSO.
  #C
  #C INPUTS
  #C     Mean   : [REAL*8(NMax)]
  #C              Array of mean values of the quantities in
  #C              this experiment (only the first N quantities are used).
  #C     Cov    : [REAL*8(NMax,NMax)]
  #C               covariances of the fluctuations.
  #C     NMax   : [INTEGER]
  #C              Physical dimension of array Mean
  #C     NSize  : [INTEGER]
  #C              Number of quantities actually involved in this
  #C              experiment.
  #C     WhichTemp: [INTEGER]
  #C              Which temperature to use: thermocouple (Tcouple)
  #C              or sonic (TSOnic): see parcnst.inc
  #C     NSta   : [REAL*8]
  #C              Start frequency numerical integration.
  #C              Popular value: -5.D0 [unit?].
  #C     NEND   : [REAL*8]
  #C              End frequency numerical integration.
  #C              Popular value: LOG(5) = 0.69897D0 [unit?].
  #C     NumINT : [INTEGER]
  #C              Number of intervals in integration.
  #C              Popular value: 19.
  #C     NS     : [INTEGER]
  #C     TauD   : [REAL*8]
  #C              Interval length for running mean.
  #C              Popular value: 0.D0 [unit?].
  #C     TAUV   : [REAL*8]
  #C              Low pass filter time constant.
  #C              Popular value: 0.D0 [unit?]
  #C     CalSonic : [REAL*8(NQQ)]
  #C              Calibration specification array of
  #C              sonic anemometer.
  #C     CalTherm : [REAL*8(NQQ)]
  #C              Calibration specification array of
  #C              thermometer.
  #C     CalHyg : [REAL*8(NQQ)]
  #C              Calibration specification array of
  #C              hygrometer.
  #C     CalCO2 : [REAL*8(NQQ)]
  #C              Calibration specification array of
  #C              CO2 sensor.
  #C
  #C OUTPUT
  #C     WXT    : [REAL*8(NMax,NMax)]
  #C              Correction factors for covariances.
  #C BUGS
  #C     In the present configuration, only correction factors are computed
  #C     for the variances and for the covariances involving the vertical
  #C     velocity. Other covariances get a factor of 1.
  #C AUTHOR
  #C     Arjan van Dijk
  #C
  #C SEE ALSO
  #C Moore, C.J. (1986): 'Frequency Response Corrections for Eddy
  #C Correlation Systems'. Boundary Layer Met. 37: 17-35.
  #C
  #C Philip, J.R. (1963): 'The Damping of Fluctuating Concentration
  #C by Continuous Sampling Through a tube' Aust. J. Phys. 16: 454-463.
  #C
  #C Leuning, R. and K.M. King (1991): 'Comparison of Eddy-Covariance
  #C Measurements of CO2 Fluxes by open- and closed-path CO2 analysers'
  #C (unpublished)
  #C HISTORY
  #C       28-05-2001: added info on which temperature should be used
  #C                   in corrections (Sonic or thermocouple)
  #C       19-09-2002: added CalCO2 in interface
  #C       27-01-2003: replaced Nint by NumInt
  #C     $Name: not supported by cvs2svn $
  #C     $Id: ec_corr.f,v 1.4 2013-03-27 00:42:09 clemens Exp $
  #C USES
  #C     Pi
  #C     EC_Ph_Obukhov
  #C     ***
  #      IMPLICIT NONE
  #      INCLUDE 'physcnst.inc'
  #      INCLUDE 'parcnst.inc'
  #
  #      INTEGER I1,I2,I3,I4,I,J,NumINT,NMax,NSize, WhichTemp
  #      REAL*8 CalSonic(NQQ),CalTherm(NQQ),CalHyg(NQQ),CALCO2(NQQ),
  #     &  GAIND,GAINV,GAINT1,GAINT2,GAINUV,GAINW,GAINQ1, GAINCO21,
  #     & TRANA,TRANQ1,TRANUV,TRANW,TRANT1,TRANT2,TRANWT1,TRANWT2,TRANWQ1,
  #     & TRANWUV,ATT,AWW,AUU,AWT,AUW,BTT,BWW,BUU,BWT,BUW,TAUD,TAUV,TAUT,
  #     &  TRANCO21, TRANWCO21,
  #     & XI,ZETA,CW,CU,WT,UW,TT,UU,WW,F,NS,C,NSTA,NEND,N,LF,X,ZL,
  #     & INTTS(NNMax,NNMAX),G(NNMAX,NNMAX),
  #     &  WXT(NMax,NMax),Mean(NMax),Cov(NMax,NMax),Ustar, Tstar, Qstar,
  #     &  SEP
  #
  #
  #      REAL*8 EC_Ph_Obukhov
  #      EXTERNAL EC_Ph_Obukhov
  #
  #C
  #C-- Declarations of constants ----------------------------------------
  #C
  #      TAUT = CalTherm(QQTime)/
  #     &  (1.D0+4.9D0*(CalTherm(QQTime)**0.5D0*Mean(U))**0.45D0)
  #      LF   = (NEND-NSTA)/DBLE(NumINT-1)    ! Interval width num. integr.
  #      C    = 1.D0/(LOG(10.D0)*LF/3.D0)     ! Constant of integration, eq.1
  #      LF   = 10.D0**LF
  #      N    = 10.D0**NSTA
  #      DO I=1,NNMAX
  #         DO J=1,NNMAX
  #            INTTS(I,J)=0.D0
  #         ENDDO
  #      ENDDO
  #
  #C Make scales for Obukhov length calculation
  #      Ustar = (Cov(U,W)**2.D0 + Cov(V,W)**2.D0)**0.25D0
  #      Tstar = -Cov(W, WhichTemp)/Ustar
  #C Take care of situation when we don't have a hygrometer
  #      IF (INT(CalHyg(QQType)) .NE. INT(DUMMY)) THEN
  #         Qstar = -Cov(W, SpecHum)/Ustar
  #      ELSE
  #         Qstar = 0
  #      ENDIF
  #      ZL = CalSonic(QQZ)/EC_Ph_Obukhov(Ustar, Tstar, Qstar,
  #     &                                 Mean(WhichTemp))
  #
  #C Initialize ATT etc
  #      ATT=0.0961D0
  #      AWW=0.838D0
  #      AUU=0.2D0*AWW
  #      AWT=0.284D0
  #      AUW=0.124D0
  #      BTT=3.124D0/ATT**0.667D0
  #      BWW=3.124D0/AWW**0.667D0
  #      BUU=3.124D0/AUU**0.667D0
  #      BWT=2.34D0/AWT**1.1D0
  #      BUW=2.34D0/AUW**1.1D0
  #      XI   = 0.0D0
  #      ZETA = (0.001D0*CalSonic(QQZ))**1.667D0
  #      CW   = 0.7285D0+1.4115D0*XI
  #      CU   = 9.546D0+1.235D0*XI/(ZETA**0.4D0)
  #
  #      IF(ZL.GE.0.D0) THEN
  #C
  #C-- Stable spectral and co-spectral function factors, eq. 20b, 21b
  #C
  #        ATT=0.0961D0+0.644D0*ZL**0.6D0
  #        AWW=0.838D0+1.172D0*ZL
  #        AUU=0.2D0*AWW
  #        AWT=0.284D0*(1.D0+6.4D0*ZL)**0.75D0
  #        AUW=0.124D0*(1.D0+7.9D0*ZL)**0.75D0
  #        BTT=3.124D0/ATT**0.667D0
  #        BWW=3.124D0/AWW**0.667D0
  #        BUU=3.124D0/AUU**0.667D0
  #        BWT=2.34D0/AWT**1.1D0
  #        BUW=2.34D0/AUW**1.1D0
  #      ELSE
  #C
  #C-- Unstable spectral and co-spectral function factors, eq. 23 -----
  #C
  #        XI   = (-ZL)**0.667D0
  #        ZETA = (0.001D0*CalSonic(QQZ))**1.667D0
  #        CW   = 0.7285D0+1.4115D0*XI
  #        CU   = 9.546D0+1.235D0*XI/(ZETA**0.4D0)
  #      END IF
  #C
  #C-- Start Simpson's rule numerical integration -----------------------
  #C     From -5 to log(5) in NumInt steps
  #C
  #      I3=0
  #      DO I1=1,INT(0.5*(NumInt+1))
  #        DO I2=2,4,2
  #          I3=I3+1
  #          IF (I3.GT.NumInt) GOTO 200
  #          I4=I2
  #          IF (I3.EQ.1)  I4=I4-1
  #          IF (I3.EQ.NumInt) I4=I4-1
  #C
  #C-- Skip integration if frequency exceeds Nyquist frequency ------
  #C
  #          IF (N.GT.(0.5D0*NS)) GOTO 999
  #
  #C
  #C-- ELECTRONIC / DIGITAL FILTERS !!
  #C-- Auto Regressive Moving Average filter response gain, eq. 19 --
  #C   Does nothing if TauD is set to zero (as above)
  #C
  #          GAIND=1.0D0
  #          X=2.0D0*PI*N*TAUD
  #          IF (X.LT.6.D0 .AND. X.GT.0.0D0) GAIND=X*X/(1.0D0+X*X)
  #C
  #C-- Butterworth filter frequency response gain, eq. 5 ------------
  #C   Does nothing if TauV is set to zero (as above)
  #C
  #          GAINV = 1.0D0
  #          GAINV=(2.0D0*PI*N*TAUV)**2.0D0
  #          GAINV=1.0D0+GAINV*GAINV
  #C
  #C-- Data aquisition co-spectral transfer function, eq. 15 (b=3) --
  #C   The documentation claims that this is not needed if one is
  #C   interested in spectrally integrated quantities
  #C         TRANA=1.0D0+(N/(NS-N))**3.0D0
  #          TRANA=1.0D0
  #
  #C
  #C-- LUW THERMOCOUPLE TEMPERATURE !!
  #C-- Thermocouple frequency response gain, eq. 2 ------------------
  #C
  #          GAINT1=1.0D0+(2.0D0*PI*N*TAUT)**2.0D0
  #C
  #C-- Thermocouple spatial averaging transfer function, eq. 7 ------
  #C
  #          TRANT1=1.0D0       !spatial averaging negligible
  #C
  #C-- W-T lateral separation transfer function, eq. 11 -------------
  #C
  #          TRANWT1=1.0D0
  #          SEP = SQRT((CalTherm(QQX)-CalSonic(QQX))**2 +
  #     &               (CalTherm(QQY)-CalSonic(QQY))**2 +
  #     &               (CalTherm(QQZ)-CalSonic(QQZ))**2)
  #          X=N/Mean(U)*SEP
  #          IF (X.GT.0.01D0) TRANWT1=EXP(-9.9D0*X**1.5D0)
  #C
  #C-- SOLENT SONIC TEMPERATURE !!
  #C-- Sonic temperature frequency response gain, eq. 2 -------------
  #C
  #          GAINT2=1.0D0       !sonic temperature gain negligible
  #C
  #C-- Sonic temperature spatial averaging transfer function, eq.7 --
  #C
  #          TRANT2=1.0D0
  #          X=2.0D0*PI*N/Mean(U)*CalSonic(QQExt4)
  #          IF (X.GT.0.02D0)
  #     &        TRANT2=(3.0D0+EXP(-X)-4.0D0*(1.0D0-EXP(-X))/X)/X
  #C
  #C-- W-T lateral separation transfer function, eq. 11 -------------
  #C
  #          TRANWT2=1.0D0       !there is no lateral separation
  #
  #C
  #C-- SOLENT SONIC HORIZONTAL WINDSPEED !!
  #C-- UV-sensor frequency response gain, eq. 2 ---------------------
  #C
  #          GAINUV=1.0D0       !sonic UV windspeed gain negligible
  #C
  #C-- UV-sensor spatial averaging transfer function, eq. 7 ---------
  #C
  #          TRANUV=1.0D0
  #          X=2.0D0*PI*N/Mean(U)*CalSonic(QQPath)
  #          IF (X.GT.0.02D0)
  #     &          TRANUV=(3.0D0+EXP(-X)-4.0D0*(1.0D0-EXP(-X))/X)/X
  #C
  #C-- W-UV lateral separation transfer function, eq. 11 ------------
  #C
  #          TRANWUV=1.0D0
  #          X = N/Mean(U)*CalSonic(QQExt3)
  #          IF (X .GT.0.01D0) TRANWUV = EXP(-9.9D0*X**1.5D0)
  #
  #C
  #C-- SOLENT SONIC VERTICAL WINDSPEED !!
  #C-- W-sensor frequency response gain, eq. 2 ----------------------
  #C
  #          GAINW=1.0D0        !sonic W windspeed gain neglectible
  #C
  #C-- W-sensor spatial averaging transfer function, eq. 9 ----------
  #C
  #          TRANW=1.0D0
  #          X=2.0D0*PI*N/Mean(U)*CalSonic(QQPath)
  #          IF (X.GT.0.04D0)
  #     &       TRANW=(1.0D0+(EXP(-X)-3.D0*(1.0D0-EXP(-X))/X)/2.0D0)*4.0D0/X
  #
  #C
  #C-- LYMANN-ALPHA OPEN PATH HYGROMETER !!
  #C-- hygrometer frequency response gain, eq. 2 ------------
  #C
  #          GAINQ1=1.0D0        !hygrometer gain neglectible
  #C
  #C-- lymann-alpha spatial averaging transfer function, eq.7 ------------
  #C
  #          TRANQ1=1.0D0
  #          X=2.0D0*PI*N/Mean(U)*CalHyg(QQPath)
  #          IF (X.GT.0.02D0)
  #     &           TRANQ1=(3.0D0+EXP(-X)-4.0D0*(1.0D0-EXP(-X))/X)/X
  #C
  #C-- W-Q lateral separation transfer function, eq. 11 -------------
  #C
  #          TRANWQ1=1.0D0
  #          SEP = SQRT((CalHyg(QQX)-CalSonic(QQX))**2 +
  #     &               (CalHyg(QQY)-CalSonic(QQY))**2 +
  #     &               (CalHyg(QQZ)-CalSonic(QQZ))**2)
  #          X=N/Mean(U)*SEP
  #          IF (X.GT.0.01D0) TRANWQ1=EXP(-9.9D0*X**1.5D0)
  #C
  #C-- CO2 sensor !!
  #C-- CO2 sensor frequency response gain, eq. 2 ------------
  #C
  #          GAINCO21=1.0D0         !CO2 sensor gain neglectible
  #C
  #C-- CO2 sensor spatial averaging transfer function, eq.7 ------------
  #C
  #          TRANCO21=1.0D0
  #          X=2.D0*PI*N/Mean(U)*CalCO2(QQPath)
  #          IF (X.GT.0.02D0) THEN
  #            TRANCO21=(3.0D0+EXP(-X)-4.0D0*(1.0D0-EXP(-X))/X)/X
  #          ENDIF
  #C
  #C-- W-CO2 lateral separation transfer function, eq. 11 -------------
  #C
  #          TRANWCO21=1.0D0
  #          SEP = SQRT((CalCO2(QQX)-CalSonic(QQX))**2 +
  #     &               (CalCO2(QQY)-CalSonic(QQY))**2 +
  #     &               (CalCO2(QQZ)-CalSonic(QQZ))**2)
  #          X=N/Mean(U)*SEP
  #          IF (X.GT.0.01D0) TRANWCO21=EXP(-9.9D0*X**1.5D0)
  #C
  #C-- Composite transfer functions, eq. 28 -------------------------
  #C
  #          DO I=1,NNMAX
  #             DO J=1,NNMAX
  #                  G(I,J) = 0.0D0
  #             ENDDO
  #          ENDDO
  #
  #          G(U,U)= TRANUV / GAINUV    !UU
  #          G(V,V)= TRANUV / GAINUV    !VV
  #          G(W,W)= TRANW  / GAINW    !WW
  #          G(TCouple, Tcouple) = TRANT1 / GAINT1    !TTth
  #          G(TSonic,TSonic)= TRANT2 / GAINT2    !TTso
  #          G(SpecHum,SpecHum)= TRANQ1 / GAINQ1    !QQ
  #          G(Humidity,Humidity)= TRANQ1 / GAINQ1    !rhov rhov
  #          G(CO2,CO2)= TRANCO21 / GAINCO21    !CO2
  #          G(SpecCO2,SpecCO2)= TRANCO21 / GAINCO21    !CO2
  #          G(U,W) = TRANWUV * SQRT (G(U,U) * G(W,W))    !WU
  #          G(W,U) = G(U,W)
  #          G(V,W) = TRANWUV * SQRT (G(V,V) * G(W,W))    !WV
  #          G(W,V) = G(V,W)
  #          G(W,TCouple) = TRANWT1 *
  #     &                   SQRT (G(W,W) * G(TCouple,TCouple))      !WTth
  #          G(TCouple,W) = G(W,TCouple)
  #          G(W,TSonic) = TRANWT2 * SQRT (G(W,W) * G(TSonic,TSonic))    !WTso
  #          G(TSonic,W) = G(W,TSonic)
  #          G(W,Humidity) = TRANWQ1 *
  #     &                   SQRT (G(W,W) * G(Humidity,Humidity))         !WQkr
  #          G(Humidity,W) = G(W,Humidity)
  #          G(W,SpecHum) = TRANWQ1 *
  #     &                   SQRT (G(W,W) * G(Humidity,Humidity))         !WQkr
  #          G(SpecHum,W) = G(W,SpecHum)
  #          G(W,CO2) = TRANWCO21 *
  #     &                   SQRT (G(W,W) * G(CO2,CO2))                   !WCO2
  #          G(CO2,W) = G(W,CO2)
  #          G(W,SpecCO2) = TRANWCO21 *
  #     &                   SQRT (G(W,W) * G(CO2,CO2))                  ! WqCO2
  #          G(SpecCO2,W) = G(W,SpecCO2)
  #          DO I=1,NNMax
  #             DO J=1,NNMax
  #                  G(I,J) = G(I,J)*TRANA*GAINV*GAIND
  #             ENDDO
  #          ENDDO
  #
  #          F=N/Mean(U)*CalSonic(QQZ)
  #          IF (ZL.LT.0.0D0) THEN
  #C
  #C-- Unstable normalised spectral and co-spectral forms ---------
  #C
  #            UU=210.0D0*F/(1.0D0+33.0D0*F)**1.667D0                    !eq. 23
  #            UU=UU+F*XI/(ZETA+2.2D0*F**1.667D0)
  #            UU=UU/CU
  #            WW=16.0D0*F*XI/(1.0D0+17.0D0*F)**1.667D0                 !eq. 22
  #            WW=WW+F/(1.0D0+5.3D0*F**1.667D0)
  #            WW=WW/CW
  #            TT=14.94D0*F/(1.0D0+24.0D0*F)**1.667D0                  !eq. 24
  #            IF (F.GE.0.15D0) TT=6.827D0*F/(1.0D0+12.5D0*F)**1.667D0
  #            WT=12.92D0*F/(1.0D0+26.7D0*F)**1.375D0                  !eq. 25
  #            IF (F.GE.0.54D0) WT=4.378D0*F/(1.0D0+3.8D0*F)**2.4D0
  #            UW=20.78D0*F/(1.0D0+31.0D0*F)**1.575D0                  !eq. 26
  #            IF (F.GE.0.24D0) UW=12.66D0*F/(1.0D0+9.6D0*F)**2.4D0
  #          ELSE
  #C
  #C-- Stable normalised spectral and co-spectral forms, eq. 20a --
  #C
  #            UU=F/(AUU+BUU*F**1.667D0)
  #            WW=F/(AWW+BWW*F**1.667D0)
  #            TT=F/(ATT+BTT*F**1.667D0)
  #            WT=F/(AWT+BWT*F**2.1D0)
  #            UW=F/(AUW+BUW*F**2.1D0)
  #          ENDIF
  #C
  #C-- Integral of co-spectral transfer function * atm. co-spectrum -
  #C
  #          INTTS(U,U)  = INTTS(U,U) + I4*G(U,U) *UU  !UU
  #          INTTS(V,V)  = INTTS(V,V) + I4*G(V,V) *UU  !VV
  #          INTTS(W,W)  = INTTS(W,W) + I4*G(W,W) *WW  !WW
  #          INTTS(TCouple,TCouple)  =
  #     &           INTTS(TCouple,TCouple) + I4*G(TCouple,TCouple)*TT !TTth
  #          INTTS(TSonic,TSonic)  =
  #     &           INTTS(TSonic,TSonic) + I4*G(TSonic,TSonic) *TT ! TTso
  #          INTTS(Humidity,Humidity)  =
  #     &           INTTS(Humidity,Humidity) + I4*G(Humidity,Humidity) *TT  !QQkr
  #          INTTS(CO2,CO2)  =
  #     &           INTTS(CO2,CO2) + I4*G(CO2,CO2) *TT  !CO2 CO2
  #          INTTS(U,W)  = INTTS(U,W) + I4*G(U,W) *UW   !WU
  #          INTTS(W,U) = INTTS(U,W)
  #          INTTS(V,W)  = INTTS(V,W) + I4*G(V,W)*UW   !WV
  #          INTTS(W,V) = INTTS(V,W)
  #          INTTS(W,TCouple) = INTTS(W,TCouple) + I4*G(W,TCouple)*WT   !WTth
  #          INTTS(TCouple,W) = INTTS(W,TCouple)
  #          INTTS(W,TSonic) = INTTS(W,TSonic) + I4*G(W,TSonic)*WT   !WTso
  #          INTTS(TSonic,W) = INTTS(W,TSonic)
  #          INTTS(W,Humidity) = INTTS(W,Humidity) + I4*G(W,Humidity)*WT  !WQkr
  #          INTTS(Humidity,W) = INTTS(W,Humidity)
  #          INTTS(W,CO2) = INTTS(W,CO2) + I4*G(W,CO2)*WT  !WQCO2
  #          INTTS(CO2,W) = INTTS(W,CO2)
  #
  #C
  #C-- Increase frequency by interval width -------------------------
  #C
  #          N=N*LF
  #        ENDDO
  #      ENDDO
  #
  # 200  CONTINUE
  #
  #C
  #C-- Final flux loss correction factors !! ----------------------------
  #C
  #
  #      DO I=1,NSize
  #        DO J=1,NSize
  #           WXT(I,J) = 1.0D0
  #        ENDDO
  #      ENDDO
  #
  #999   CONTINUE
  #      WXT(U,U) = C/INTTS(U,U)              !UU
  #      WXT(V,V) = C/INTTS(V,V)              !VV
  #      WXT(U,V) = WXT(U,U)                  !UV
  #      WXT(V,U) = WXT(U,V)                  !VU
  #      WXT(W,W) = C/INTTS(W,W)              !WW
  #      WXT(W,U) = C/INTTS(U,W)              !WU
  #      WXT(U,W) = WXT(W,U)
  #      WXT(W,V) = C/INTTS(V,W)              !WV
  #      WXT(V,W) = WXT(W,V)
  #
  #      WXT(W,TSonic) = C/INTTS(W,TSonic)    !WTso
  #      WXT(TSonic,W) = WXT(W,TSonic)
  #      WXT(TSonic,TSonic) = C/INTTS(TSonic,TSonic)  !TTso
  #
  #      WXT(W,TCouple) = C/INTTS(W,TCouple)  !WTth
  #      WXT(TCouple,W) = WXT(W,TCouple)
  #      WXT(TCouple,TCouple) = C/INTTS(TCouple,TCouple)    !TTth
  #
  #      WXT(W,Humidity) = C/INTTS(W,Humidity)   !WQly
  #      WXT(Humidity,W) = WXT(W,Humidity)
  #      WXT(Humidity,Humidity) = C/INTTS(Humidity,Humidity)  !QQly
  #
  #      WXT(W,SpecHum)       = WXT(W,Humidity)
  #      WXT(SpecHum,W)       = WXT(Humidity,W)
  #      WXT(SpecHum,SpecHum) = WXT(Humidity,Humidity)
  #
  #      WXT(W,CO2) = C/INTTS(W,CO2)       ! W rhoCO2
  #      WXT(CO2,W) = WXT(W,CO2)
  #      WXT(CO2,CO2) = C/INTTS(CO2,CO2)  ! rhoCO2^2
  #
  #      WXT(W,SpecCO2)       = WXT(W,CO2)
  #      WXT(SpecCO2,W)       = WXT(CO2,W)
  #      WXT(SpecCO2,SpecCO2) = WXT(CO2,CO2)
  #      RETURN
  #      END
  #
  #
  #
  #
  #
  #      SUBROUTINE EC_C_F02(WXT,NMax,NSize,Lower,Upper,Cov,TolCov)
  #C     ****f* ec_corr.f/EC_C_F02
  #C NAME
  #C     EC_C_F02
  #C SYNOPSIS
  #C     CALL EC_C_F02(WXT, NMax, NSize, Lower, Upper, Cov, TolCov)
  #C FUNCTION
  #C     Apply frequency response corrections for sensor response, path
  #C     length averaging, sensor separation, signal processing and dampening
  #C     of fluctuations in a tube. Based on publications given in SEE ALSO
  #C INPUTS
  #C     WXT    : [REAL*8(NMax,NMax)]
  #C              Correction factors for covariances.
  #C     NMax   : [INTEGER]
  #C              Physical dimension of array Mean
  #C     NSize  : [INTEGER]
  #C              Number of quantities actually involved in this
  #C              experiment.
  #C     Lower  : [REAL*8]
  #C              Lower acceptance limit for frequency-response
  #C              factors. Correction factors smaller than Lower are
  #C              set to 1.
  #C     Upper  : [REAL*8]
  #C              Upper acceptance limit for frequency-response
  #C              factors. Correction factors larger than Upper are
  #C              Which temperature to use: thermocouple (Tcouple)
  #C              or sonic (TSOnic): see parcnst.inc
  #C OUTPUT
  #C     Cov    : [REAL*8(NMax,NMax)]
  #C              covariances of the fluctuations.
  #C     TolCov : [REAL*8(NMax,NMax)]
  #C              tolerances in covariances
  #C
  #C SEE ALSO
  #C     Moore, C.J. (1986): 'Frequency Response Corrections for Eddy
  #C     Correlation Systems'. Boundary Layer Met. 37: 17-35.
  #C
  #C     Philip, J.R. (1963): 'The Damping of Fluctuating Concentration
  #C     by Continuous Sampling Through a tube' Aust. J. Phys. 16: 454-463.
  #C
  #C     Leuning, R. and K.M. King (1991): 'Comparison of Eddy-Covariance
  #C     Measurements of CO2 Fluxes by open- and closed-path CO2 analysers'
  #C     (unpublished)
  #C
  #C HISTORY
  #C     28-05-2001: added info on which temperature should be used
  #C                 in corrections (Sonic or thermocouple)
  #C     $Name: not supported by cvs2svn $
  #C     $Id: ec_corr.f,v 1.4 2013-03-27 00:42:09 clemens Exp $
  #C     ***
  #
  #      IMPLICIT NONE
  #      INCLUDE 'parcnst.inc'
  #
  #      INTEGER I,J,NMax,NSize
  #      REAL*8 WXT(NMax,NMax),Cov(NMax,NMax),Lower,Upper,TolCov(NMax,NMax)
  #
  #      DO i=1,NSize
  #        DO j=1,NSize
  #          IF ((WXT(i,j).GE.Lower).AND.(WXT(i,j).LE.Upper)
  #     &        .AND.COV(i,j).NE.DUMMY.AND.TOLCOV(i,j).NE.DUMMY) THEN
  #            Cov(i,j) = Cov(i,j)*WXT(i,j)
  #C
  #C The tolerance is augmented by half the amount added by frequency-
  #C response correction.
  #C
  #            TolCov(i,j) = SQRT(TolCov(i,j)**2.D0+
  #     &         (0.5D0*Cov(i,j)*(WXT(i,j)-1.D0))**2.D0)
  #          ENDIF
  #        ENDDO
  #      ENDDO
  #
  #      RETURN
  #      END
  #



## ----------------------------------------------------------------
#
#C NAME ECPACK
#C     EC_M_MapMtx
#C FUNCTION
#C     Calculates the image of "b" under the map "a"; y(i) = a(ij)b(j)
#C INPUTS
#C     a      : the mapping matrix
#C     b      : the vector to be mapped
#C OUTPUT 
#C     y      : the image of the map
def mapmtx(a,b):
   return b.apply(lambda x: np.array(a).dot(x), axis=1,raw=True) 
  
## ----------------------------------------------------------------
#
#C Contribution of other gases especially oxygen absorb
#C some of the radiation at the wavelengths at which the
#C hygrometer works.
#C NAME ECPACK
#C     EC_C_Oxygen1
#C     EC_C_Oxygen2
#C INPUTS
#C     MeanT     : Mean temperature (Kelvin)
#C     Covs      : Covariances
#C     P         : Atmospheric pressure (Pa)
#C     HygType   : Type of hygrometer (see parcnst.inc for codes)
#C     WhichTemp : Use thermocouple temperature or sonic temperature ?
#C                 (Tcouple or TSonic, codes in parcnst.inc)
#C OUTPUT
#C     Cov       : [REAL*8(Nmax,Nmax)] (in/out)
#C                 Covariances
#C NOTES
#C     Currently this routine knows about three types of hygrometer:
#C        ApCampKrypton : the KH20 krypton hygrometer from Campbell Sci.
#C        ApMierijLyma  : the Lymann-alpha hygrometer from Mierij Meteo
#C        ApLiCor7500   : the LiCor IR  hygrometer (not sensitive to O2)
def oxygen(MeanT,Covin,P,HygType,WhichTemp):
  #C Intialize GenKo eand GenKw
  #      GenKo = 0.0D0
  #      GenKw = 1.0D0
  #      IF (HygType .EQ. ApCampKrypton) THEN
  #          GenKo = KoK
  #          GenKw = KwK
  #      ELSE IF (HygType .EQ. ApMierijLyma) THEN
  #          GenKo = KoLa
  #          GenKw = KwLa
  #      ELSE IF (HygType .EQ. ApLiCor7500) THEN
  #          GenKo = 0.0D0
  #          GenKw = 1.0D0
  #      ENDIF

  # Intialize GenKo eand GenKw
  GenKo = 0.0
  GenKw = 1.0
  if HygType == 'ApCampKrypton':
      GenKo = 0.0038              # [m^{3} g^{-1} cm^{-1}]
      GenKw = 0.143               # [m^{3} g^{-1} cm^{-1}]
  if HygType == 'ApMierijLyma':
      GenKo = 0.001085            # [m^{3} g^{-1} cm^{-1}]
      GenKw = 0.09125             # [m^{3} g^{-1} cm^{-1}]
  if HygType == 'ApLiCor7500':
      GenKo = 0.0
      GenKw = 1.0
  
  #      OXC = FracO2*MO2*P*GenKo/(RGas*MeanT**2.D0*GenKw)
  #
  #      DO i = 1,N
  #        Factor(i) = 1.D0 + OXC*Cov(i,WhichTemp)/Cov(i,Humidity)
  #        IF ((i.EQ.Humidity).OR.(i.EQ.SpecHum))
  #     &       Factor(i) = Factor(i)**2.D0
  #      ENDDO
  
  # fraction of O2 molecules in air  
  oxc = ec.FracO2*ec.M_O2*P*GenKo/(ec.r_gas* MeanT**2 *GenKw)

  for v in ec.ecvar:
    factor[v] = ( 1. + oxc*Covs.loc[v,WhichTemp]/Covs.loc[v,'h2o'] )
    if v=='h2o' or v=='q':
      factor[v] =  factor[v]**2
  
 
  #      REAL*8 Cov(NMax,NMax),Factor(NMax)
  #      DO i = 1,N
  #        Cov(i,Humidity) = Factor(i)*Cov(i,Humidity)
  #        Cov(i,SpecHum ) = Factor(i)*Cov(i,SpecHum )
  #        Cov(Humidity,i) = Cov(i,Humidity)
  #        Cov(SpecHum ,i) = Cov(i,SpecHum )
  #      ENDDO

  Covs=Covin.copy()
  for v in ec.ecvar:
    Covs.loc[v,'h2o'] = factor[v]*Covs.loc[v,'h2o']
    Covs.loc[v,'q'  ] = factor[v]*Covs.loc[v,'q']
    Covs.loc['h2o',v] = Covs.loc[v,'h2o']
    Covs.loc['q',v]   = Covs.loc[v,'q']

  return Covs

## ----------------------------------------------------------------
#
#  To calibrate a sonic signal according to wind tunnel
#  calibration (for the moment this works for apparatus 6,
#  i.e. a wind tunnel calibrated sonic)
#
def scal(conf,raw):
  #
  #C NOTES
  #C     The method is based on a wind tunnel calibration of the sonic
  #C     The real velocity components can be derived from the
  #C     measured components and the real azimuth and elevation angle.
  #C     But the latter are not known and have to be determined
  #C     iteratively from the measured components. The relationship
  #C     between the real components and the measured components is:
  #C
  #C     Ureal =  Umeas/(UC1*(1 - 0.5*
  #C                   ((Azi + (Elev/0.5236)*UC2)*
  #C                    (1 - UC3*Abs(Elev/0.5236)))**2 ))
  #C     Vreal =  Vmeas*(1 - VC1*Abs(Elev/0.5236))
  #C     Wreal =  Wmeas/(WC1*(1 - 0.5*(Azi*WC2)**2))
  #C     and
  #C     Azi = arctan(V/U)
  #C     Elev = arctan(W/sqrt(U**2 + V**2))
  #C
  #C     where UC1, UC2, UC3, VC1, WC1, WC2 are fitting coefficients.
  #C     An azimuth angle of zero is supposed to refer to a wind
  #C     direction from the most optimal direction (i.e. the 'open'
  #C     side of a sonic). Samples with an absolute azimuth angle of
  #C     more than 40 degrees are rejected.
  #
  #
  #      UC1 = Cal(QQExt6)
  #      UC2 = Cal(QQExt7)
  #      UC3 = Cal(QQExt8)
  #      VC1 = Cal(QQExt9)
  #      WC1 = Cal(QQExt10)
  #      WC2 = Cal(QQExt11)
  UC1=ecconfig.get(conf,'QQExt6', group='SonCal',kind='float')
  UC2=ecconfig.get(conf,'QQExt7', group='SonCal',kind='float')
  UC3=ecconfig.get(conf,'QQExt8', group='SonCal',kind='float')
  VC1=ecconfig.get(conf,'QQExt9', group='SonCal',kind='float')
  WC1=ecconfig.get(conf,'QQExt10',group='SonCal',kind='float')
  WC2=ecconfig.get(conf,'QQExt11',group='SonCal',kind='float')

  #
  #      ITMAX = 20
  #      NITER = 0
  #      AziOld = 9999D0
  #      ElevOld = 9999D0
  #      AziNew = ATAN(VDum/UDum)
  #      ElevNew = ATAN(WDum/SQRT(UDum**2 + VDum**2))
  ITMAX = 20
  
  # copy input data to output data frame
  # (will be overwritten subsequently)  
  corr=raw[['ux','uy','uz']]

  for i in corr.index:
    UDum = corr.ix[i,'ux']
    VDum = corr.ix[i,'uy']
    WDum = corr.ix[i,'uz']

    NITER = 0
    AziOld = 9999.
    ElevOld = 9999.
    AziNew = np.arctan(VDum/UDum) 
    ElevNew = np.arctan(WDum/np.sqrt(UDum**2 +VDum**2))
#
#      UCorr = UDum
#      VCorr = VDum
#      WCorr = WDum
    UCorr = UDum
    VCorr = VDum
    WCorr = WDum

#      IF (ABS(AziNew) .LE. 0.698) THEN
#         DO WHILE (((ABS(AziNew-AziOld) .GT. 1./60) .OR.
#     &              (ABS(ElevNew-ElevOld) .GT. 1./60)) .AND.
#     &           (NITER .LT. ITMAX))
#            UCorr =  UDum/(UC1*(1.D0 - 0.5D0*
#     &              ((AziNew + (ElevNew/0.5236D0)*UC2)*
#     &              (1 - UC3*Abs(ElevNew/0.5236D0))
#     &              )**2        )
#     &                     )
#            VCorr =  VDum*(1 - VC1*Abs(ElevNew/0.5236D0))
#            WCorr =  WDum/(WC1*(1.D0 - 0.5D0*(ElevNew*WC2)**2))
#
#            AziOld = AziNew
#            ElevOld = ElevNew
#
#            AziNew = ATAN(Vcorr/UCorr)
#            ElevNew = ATAN(Wcorr/SQRT(UCorr**2 + VCorr**2))
#
#            NITER = NITER + 1
#         ENDDO
#      ENDIF
#
#      IF ((NITER .EQ. ITMAX) .OR. (ABS(AziNew) .GT. 0.698)) THEN
#         UError = .TRUE.
#         VError = .TRUE.
#         WError = .TRUE.
#      ELSE
#         UDum = UCorr
#         VDum = VCorr
#         WDum = WCorr
#      ENDIF

    if (np.abs(AziNew) <= 0.698):
      while (((np.abs(AziNew-AziOld) > 1./60.) or
              (np.abs(ElevNew-ElevOld) > 1./60.)) and
               (NITER .LT. ITMAX)):
        UCorr =  UDum/(UC1*(1. - 0.5*
               ((AziNew + (ElevNew/0.5236)*UC2)*
               (1 - UC3*np.abs(ElevNew/0.5236))
               )**2        )
                      )
        VCorr =  VDum*(1 - VC1*np.abs(ElevNew/0.5236))
        WCorr =  WDum/(WC1*(1. - 0.5*(ElevNew*WC2)**2))

        AziOld = AziNew
        ElevOld = ElevNew

        AziNew = np.arctan(VCorr/UCorr)
        ElevNew = np.arctan(WCorr/np.sqrt(UCorr**2 + VCorr**2))

        NITER = NITER + 1

    if ((NITER == ITMAX) or (np.abs(AziNew) > 0.698)):
      UCorr = np.nan
      VCorr = np.nan
      WCorr = np.nan

    corr.ix[i,'ux'] = UCorr
    corr.ix[i,'uy'] = VCorr
    corr.ix[i,'uz'] = WCorr

  return corr


#-----------------------------------------------------------------------
#
#C     Compute correction factor for partial Schotanus et al. 
#C     Apply correction factor for humidity of sonic temperature, 
#C     and of all covariances with sonic temperature.
#C     Sidewind-correction has already been applied in the
#C     routine where the sonic signal is calibrated.
#C NAME ECPACK
#C     EC_C_Schot1
#C     EC_C_Schot2
#C INPUTS
#C     MeanQ    : mean specific humidity  (kg/kg)
#C     MeanTSon : mean sonic temperature (Kelvin)
#C     Cov      : covariance matrix of calibrated signals
#C OUTPUT
#C     Cov      : [REAL*8(NMax,NMax)] (in/out)
#C                covariance matrix of calibrated signals
def schotanus1(MeanQ,MeanTSon,Covin):
  #      DO i = 1,N
  #        Factor(i) = 1.D0 - 0.51D0*MeanQ
  #     &      -0.51D0*MeanTSon*Cov(i,SpecHum)/Cov(i,TSonic)
  #        IF (i.EQ.TSonic) Factor(i) = Factor(i)**2.D0
  #      ENDDO
  #
  #      TSonFact = 1.D0/(1.D0+0.51D0*MeanQ)
  factor={}
  for v in ec.ecvar:
    factor[v] = ( 1. -0.51*MeanQ 
                 -0.51*MeanTSon*Covs.loc[v,'q']/Covs.loc[v,'ts'] )
    if v=='ts':
      factor[v] =  factor[v]**2           
  TSonFact = 1./(1. + 0.51 * MeanQ)   
  
  #      DO i = 1,N
  #         Cov(i,TSonic) = Factor(i)*Cov(i,TSonic)
  #         Cov(TSonic,i) = Cov(i,TSonic)
  #      ENDDO
  #
  #      MeanTSon = MeanTSon*TSonFact
  Covs=Covin.copy()
  for v in ec.ecvar:
    Covs.loc[v,'ts'] = factor[v]*Covs.loc[v,'ts']
    Covs.loc['ts',v] = Covs.loc[v,'ts']
    
  MeanTSonCorr = MeanTSon*TSonFact
  
  return Covs,MeanTSonCorr


# ----------------------------------------------------------------
#
# Schotanus correction
#
# To do humidity part of Schotanus et al. correction on a
# raw sample of sonic temperature, while specific humidity is not
# yet known: to get specific humidity from the measured
# Rhov one needs a temperature: if no thermocouple available
# the only temperature is the sonic temperature.
# (TSonic depends on specific humidity, to compute specific
# humidity, one needs a temperature, Tsonics depends on
# specific humidity ....etc.)
# Sidewind-correction has already been applied in the
# routine where the sonic signal is calibrated.
#
# Input
#     temp    : Sonic temperature (without hyumidity correction) (Kelvin)
#     rhov    : absolute humidity (kg/m^3)
#     press   : atmospheric pressure (Pa)
# Returns:      corrected sonic temperature (Kelvin)
def schotanus3(temp,rhov,press):
#      IF (TEMP.NE.DUMMY) THEN
#        IF (RHOV.NE.DUMMY.AND.Press.NE.DUMMY) THEN
#          SPHUM = EC_Ph_Q(Temp, Rhov, Press)
#          SPHUMNEW = 1.0D0
#          NEWTEMP = Temp
#C Does this converge ?
#          DO WHILE (ABS((SPHUM - SPHUMNEW)/SPHUM) .GT. 0.0001)
#            NEWTEMP = TEMP/(1.D0+0.51D0*SPHUM)
#            SPHUMNEW = SPHUM
#            SPHUM = EC_Ph_Q(NEWTEMP, Rhov, Press)
#          ENDDO
#        ELSE
#          NEWTEMP = Temp
#        ENDIF
#      ELSE
#        NEWTEMP=DUMMY
#      ENDIF
#      EC_C_Schot3 = NEWTEMP
#      RETURN
#      END
  if not (np.isnan(temp) or np.isnan(rhov) or np.isnan(press)):
    sphum = ec.spechum(rhov,temp,press)
    sphumnew = 1.
    newtemp = temp
    while (np.abs((sphum - sphumnew)/sphum) > 0.0001):
      newtemp = temp/(1.+0.51*sphum)
      sphumnew =  sphum
      sphum = ec.spechum(rhov,newtemp,press)
  else:
    newtemp = np.nan
    
  return newtemp
  
# ----------------------------------------------------------------
#C Give matrix for rotation about a KNOWN pitch-angle
#C around vector (0,1,0).
#C ECPACK NAME
#C     EC_C_T08 
#C INPUTS
#C     Direction : pitch angle
#C OUTPUT
#C     Pitch     : rotation tensor
#
def tilt_matrix_pitch(Direction):
  #
  #      SinTheta = SIN(PI*Direction/180.D0)
  #      CosTheta = COS(PI*Direction/180.D0)
  sintheta = np.sin(Direction*ec.deg2rad)
  costheta = np.cos(Direction*ec.deg2rad)
  #
  #      Pitch(1,1) = CosTheta
  #      Pitch(1,2) = 0.D0
  #      Pitch(1,3) = SinTheta
  #      Pitch(2,1) = 0.D0
  #      Pitch(2,2) = 1.D0
  #      Pitch(2,3) = 0.D0
  #      Pitch(3,1) = -SinTheta
  #      Pitch(3,2) = 0.D0
  #      Pitch(3,3) = CosTheta
  Pitch=pd.DataFrame([[ costheta, 0., sintheta],
                      [       0., 1.,       0.],
                      [-sintheta, 0., costheta]],
                       index=range(3),columns=range(3))
  return Pitch
 
# ----------------------------------------------------------------
#C Give matrix for rotation about a KNOWN pitch-angle
#C around vector (0,1,0).
#C ECPACK NAME
#C     EC_C_T10
#C INPUTS
#C     Direction : pitch angle
#C OUTPUT
#C     Roll      : rotation tensor
#
def tilt_matrix_roll(Direction):
  #
  #      SinRoll = SIN(PI*Direction/180.D0)
  #      CosRoll = COS(PI*Direction/180.D0)
  sinroll = np.sin(Direction*ec.deg2rad)
  cosroll = np.cos(Direction*ec.deg2rad)
  #
  #      Roll(1,1) = 1.D0
  #      Roll(1,2) = 0.D0
  #      Roll(1,3) = 0.D0
  #      Roll(2,1) = 0.D0
  #      Roll(2,2) = CosRoll
  #      Roll(2,3) = SinRoll
  #      Roll(3,1) = 0.D0
  #      Roll(3,2) = -SinRoll
  #      Roll(3,3) = CosRoll
  Roll=pd.DataFrame([[ 1.,      0.,      0.],
                     [ 0., cosroll, sinroll],
                     [ 0.,-sinroll, cosroll]],
                    index=range(3),columns=range(3))
  return Roll

 
# ----------------------------------------------------------------
#C Give matrix for rotation about a KNOWN pitch-angle
#C around vector (0,1,0).
#C ECPACK NAME
#C     EC_C_T06
#C INPUTS
#C     Direction : yaw angle
#C OUTPUT
#C     Pitch     : rotation tensor
#
def tilt_matrix_yaw(Direction):

  #      SinPhi = SIN(PI*Direction/180.D0)
  #      CosPhi = COS(PI*Direction/180.D0)
  singamma = np.sin(Direction*ec.deg2rad)
  cosgamma = np.cos(Direction*ec.deg2rad)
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
  Yaw=pd.DataFrame([[ cosgamma, singamma, 0.],
                    [-singamma, cosgamma, 0.],
                    [       0.,       0., 1.]],
                   index=range(3),columns=range(3))
  return Yaw

# ----------------------------------------------------------------
#
#C Give yaw-angle to transform coordinate system such that
#C v_mean = 0 (no mean lateral horizontal velocity component)
#C NAME ECPACK
#C     EC_C_T07
#C INPUTS
#C     MeanU     : mean u-velocity
#C     MeanV     : mean v-velocity
#C OUTPUT
#C     Direction : yaw angle (degree)
def tilt_mean_dir(MeanU, MeanV):
  #      UHor = (MeanU**2+MeanV**2)**0.5D0
  #      SinPhi = MeanV/UHor
  #      CosPhi = MeanU/UHor
  #      Direction = 180.D0*ACOS(CosPhi)/PI
  #      IF (SinPhi.LT.0.D0) Direction = 360.D0-Direction
  UHor=np.sqrt(MeanU**2 + MeanV**2)
  SinPhi = MeanV/UHor
  CosPhi = MeanU/UHor
  Direction = np.arccos(CosPhi)/ec.deg2rad
  if SinPhi < 0.:
    Direction = 360. - Direction
  return Direction  

# ----------------------------------------------------------------
#
#C Give roll angle to transform coordinate system such
#C that Cov(V,W) = 0  (vertical velocity fluctuations are
#C independent from horizontal fluctuations)
#C
#C NAME ECPACK
#C     EC_C_T11
#C INPUTS
#C     CovVV     : vv-covariance
#C     CovVW     : vw-covariance
#C     CovWW     : ww-covariance
#C OUTPUT
#C     Direction : roll angle (degree)
def tilt_mean_roll(CovVV, CovVW, CovWW):
  #
  #      Arg1 = 2*CovVW
  #      Arg2 = -CovVV+CovWW
  #      IF (Arg2.LT.0.D0) THEN
  #        RollAngl =  0.5D0*ATAN2(Arg1,-Arg2)
  #      ELSE
  #        RollAngl = -0.5D0*ATAN2(Arg1, Arg2)
  #      ENDIF
  #      Direction = 180.D0*RollAngl/Pi
  #
  Arg1 = 2*CovVW
  Arg2 = -CovVV+CovWW
  if Arg2 < 0. :
    RollAngl =  0.5 * np.atan2(Arg1,-Arg2)
  else:
    RollAngl = -0.5 * np.atan2(Arg1, Arg2)
  Direction = RollAngl/ec.deg2rad
  return Direction  


# ----------------------------------------------------------------
#
#C     Give pitch angle to transform coordinate system such
#c     that w_mean = 0 (no mean vertical velocity component)
#C NAME ECPACK
#C     EC_C_T09
#C INPUTS
#C     MeanU     : mean u-velocity
#C     MeanV     : mean W-velocity
#C OUTPUT
#C     Direction : pitch angle (degree)
def tilt_mean_vert(MeanU,MeanW):
  #
  #      UTot = (MeanU**2+MeanW**2)**0.5D0
  #      SinTheta = MeanW/UTot
  #      Direction = 180.D0*ASIN(SinTheta)/PI
  UTot = np.sqrt(MeanU**2+MeanW**2)
  SinTheta = MeanW/UTot
  Direction = np.arcin(SinTheta)/ec.dec2rad

  return Direction

# ----------------------------------------------------------------
#C     Routine to change coordinate system according to tensor "Map".
#C     This routine is called by all tilt-correction procedures.
#C     Both the mean velocity and the Reynoldsstresses and the
#C     covariances of all velocity components with other quantities
#C     are rotated.
#C NAME ECPACK
#C     EC_C_T05
#C     EC_C_T03
#C     EC_C_T04
#C INPUTS
#C     Meani   : means of all variables
#C     Covi    : covariances of all variables
#C     Map     : rotation tensor
#C OUTPUT
#C     Meano   : means of all variables
#C     Covo    : covariances of all variables
def tilt_rot_mean(Meani, Covi, Map):
  #
  #      CALL EC_C_T03(Mean,NMax,N,Cov,Speed,Stress,DumVecs,NNMax)
    #      DO i = U,W
    #        Speed(i) = Mean(i)
    #        DO j = U,W
    #          Stress(i,j) = Cov(i,j)
    #        ENDDO
    #        DO j = 4,N
    #          DumVecs(i,j) = Cov(i,j)
    #        ENDDO
    #      ENDDO
  xyz=['ux','uy','uz']
  oth=[x not in xyz for x in ec.ecvar]
  Speed=Meani[xyz]
  Stress=pd.DataFrame([[Covi.loc[i,j] for j in xyz] for i in xyz],
                      index=xyz,columns=xyz)
  DumVec=pd.DataFrame([[Covi.loc[i,j] for j in oth] for i in xyz],
                      index=oth,columns=xyz)
  #      CALL EC_M_MapVec(Map,Speed,Speed)
  Speed=Map.dot(Speed)
  #      CALL EC_M_MapMtx(Map,Stress,Stress)
  Stress=mapmtx(Map,Stress)
  #      DO j = 4,N
  #        CALL EC_M_MapVec(Map,DumVecs(1,j),DumVecs(1,j))
  for i in oth:
    [DumVec.loc[x,i] for x in xyz]=Map.dot([DumVec.loc[x,i] for x in xyz])
  #      ENDDO
  #      CALL EC_C_T04(Speed,Stress,DumVecs,NNMax,Mean,NMax,N,Cov)
    #      DO i = U,W
    #        Mean(i) = Speed(i)
    #        DO j = U,W
    #          Cov(i,j) = Stress(i,j)
    #        ENDDO
    #        DO j = 4,N
    #          Cov(i,j) = DumVecs(i,j)
    #          Cov(j,i) = Cov(i,j)
    #        ENDDO
    #      ENDDO
  Meano=Meani.copy()
  Meano[xyz]=Speed
  Covo=Covi.copy()
  [[Covo.loc[i,j] for j in xyz] for i in xyz]=[[Stress.loc[i,j] for j in xyz] for i in xyz]
  [[Covo.loc[i,j] for j in oth] for i in xyz]=[[DumVec.loc[i,j] for j in oth] for i in xyz]
  [[Covo.loc[j,i] for j in oth] for i in xyz]=[[Covo.loc[i,j] for j in oth] for i in xyz]
  #
  #      RETURN
  #      END
  return Meano,Covo
  
# ----------------------------------------------------------------
#C     Routine to change coordinate system according to tensor "Map".
#C     This routine is called by all tilt-correction procedures.
#C     Only the raw velocity is rotated.
#C INPUTS
#C     Sample   : samples of all variables
#C     Map     : rotation tensor
#C OUTPUT
#C     Rotated : samples of all variables
def tilt_rot_speed(Sample, Map):
  xyz=['ux','uy','uz']
  Speed=Sample[xyz]
  Speed=Map.dot(Speed)
  Rotated=Sample.copy()
  Rotated[xyz]=Speed

  return Rotated