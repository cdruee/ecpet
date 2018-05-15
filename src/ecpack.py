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
# Constants to characterize types of measurement apparatus, all starting
# with ''Ap''
#
def code_ap(i):
  ap=['Undefined',
      'ApCSATSonic',   # 1
      'ApTCouple',
      'ApCampKrypton',
      'ApPt100',
      'ApPsychro',
      'ApSon3Dcal',
      'ApMierijLyma',
      'ApLiCor7500',
      'ApKaijoTR90',
      'ApKaijoTR61',
      'ApGillSolent',
      'ApGenericSonic']
  if not i in range(len(ap)):
    i=0
  logging.insane('code Ap {:d}: "{:s}"'.format(i,ap[i]))
  return ap[i]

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
def schotanus1(MeanQ,MeanTSon,Covs):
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
      factor[v] =  factor[v]**2.            
  TSonFact = 1./(1. + 0.51 * MeanQ)   
  
  #      DO i = 1,N
  #         Cov(i,TSonic) = Factor(i)*Cov(i,TSonic)
  #         Cov(TSonic,i) = Cov(i,TSonic)
  #      ENDDO
  #
  #      MeanTSon = MeanTSon*TSonFact
  for v in ec.ecvar:
    Covs.loc[v,'ts'] = factor[v]*Covs.loc[v,'ts']
    Covs.loc['ts',v] = Covs.loc[v,'ts']
    
  MeanTSon = MeanTSon*TSonFact
  
  return cov,MeanTSon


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