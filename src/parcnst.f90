
!  parcnst.inc, part of ecpack

!  Copyright (C)
!    1998-2000   Arjan van Dijk, Wageningen University, The Netherlands
!    2000-2002   Arjan van Dijk, IMAU, The Netherlands
!    1999-2004   Arnold Moene, Wageningen University, The Netherlands

! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:19:39

!  This program is free software; you can redistribute it and/or
!  modify it under the terms of the GNU General Public License
!  as published by the Free Software Foundation; either version 2
!  of the License, or (at your option) any later version.

!  This program is distributed in the hope that it will be useful,
!  but WITHOUT ANY WARRANTY; without even the implied warranty of
!  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
!  GNU General Public License for more details.

!  You should have received a copy of the GNU General Public License
!  along with this program; if not, write to the Free Software
!  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA  02111-1307, USA.


!     ****f* parcnst.inc/parcnst.inc
! NAME
!     parcnst.inc
! FUNCTION
!     include file that defines various parameters (indicating
!     instruments etc.)
!     ***

MODULE parcnst

  ! Constants to indicate files

  INTEGER :: infile,outfile,tempfile,dumpfile,fluxfile,datafile,  &
      trendfile,intervalfile,  ecconffile, plfintfile, plffile
  PARAMETER(infile    = 13)
  PARAMETER(outfile   = 14)
  PARAMETER(tempfile  = 15)
  PARAMETER(dumpfile  = 16)
  PARAMETER(fluxfile  = 17)
  PARAMETER(datafile  = 18)
  PARAMETER(trendfile = 19)
  PARAMETER(intervalfile = 20)
  PARAMETER(plfintfile = 21)  ! File in which intermediate mean velocities are written
  PARAMETER(plffile   = 22)     ! File to which planerfit results are written

  ! If Ecconffile is set to 5, input is read from standard input
  ! else a file named 'ecconf' is opened
  PARAMETER(ecconffile = 5)

  ! Constants used for maximum array dimensions

  INTEGER :: mmmax,nnmax,mmaxdelay,nnnmax, nmaxorder, nmaxphys,  &
      nmaxexp, maxblock

  PARAMETER(mmmax = 100000) ! Maximum number of samples allowed
  PARAMETER(mmaxdelay =  8) ! Largest allowed delay between channels [number of samples]
  PARAMETER(nmaxorder =  6) ! Maximum order of calibration polynomial
  PARAMETER(maxblock  = 1024) ! Maximum number of blocks in block detrending

  ! These constants are used to indicate *un*calibrated quantities
  ! If you add a variable here, increase NNNMax as well!


  INTEGER :: quu,quv,quw,qutsonic,qutcouple,quhumidity,  &
      qudoy, quhourmin, qusec, qudiagnost, qutref, quco2, qusspeed
  ! Maximum number of uncalibrated quantities in 1 sample
  PARAMETER(nnnmax    = 13)

  PARAMETER(quu       = 1)
  PARAMETER(quv       = 2)
  PARAMETER(quw       = 3)
  PARAMETER(qutsonic  = 4)
  PARAMETER(qutcouple = 5)
  PARAMETER(quhumidity= 6)
  PARAMETER(quco2     = 7)
  PARAMETER(qudoy     = 8)
  PARAMETER(quhourmin = 9)
  PARAMETER(qusec     = 10)
  PARAMETER(qudiagnost= 11)
  PARAMETER(qutref    = 12)
  PARAMETER(qusspeed  = 13)

  ! These constants are used to indicate calibrated quantities
  ! If you add a variable here, increase NNMax as well!

  INTEGER :: u,v,w,tsonic,tcouple,humidity,spechum,ttime, tref, co2, specco2

  PARAMETER(nnmax    = 11) ! Maximum number of calibrated quantities in 1 sample

  PARAMETER(u        = 1)
  PARAMETER(v        = 2)
  PARAMETER(w        = 3)
  PARAMETER(tsonic   = 4)
  PARAMETER(tcouple  = 5)
  PARAMETER(humidity = 6)
  PARAMETER(spechum  = 7)
  PARAMETER(co2      = 8)
  PARAMETER(specco2  = 9)
  PARAMETER(ttime    = 10)
  PARAMETER(tref     = 11)


  CHARACTER (LEN=6) :: qname(nnmax)
  DATA qname /'     u',  &
      '     v', '     w',  &
      '  TSon', '  TCop',  &
      '  rhoV', '     q',  &
      'rhoCO2', '  qCO2',  &
      '  time', '  Tref'/

  CHARACTER (LEN=9) :: uname(nnmax)
  DATA uname /'    [m/s]',  &
      '    [m/s]', '    [m/s]',  &
      '      [K]', '      [K]',  &
      '[kg/m^3]', '  [kg/kg]',  &
      '[kg/m^3]', '  [kg/kg]',  &
      '     [hr]', '      [K]'/
  INTEGER :: qphsonic, qphtc, qplve, qplvewebb,  &
      qpustar, qptau, qpfco2, qpfco2webb,  &
      qpmeanw, qpvectwind, qpdirfrom, qpsumlve, qpsumfco2, qprhoson, qprhotc
  ! Maximum number of physical quantities
  PARAMETER(nmaxphys  = 15)

  PARAMETER (qprhoson   = 1)
  PARAMETER (qprhotc    = 2)
  PARAMETER (qpmeanw    = 3)
  PARAMETER (qpvectwind = 4)
  PARAMETER (qpdirfrom  = 5)
  PARAMETER (qphsonic   = 6)
  PARAMETER (qphtc      = 7)
  PARAMETER (qplve      = 8)
  PARAMETER (qplvewebb  = 9)
  PARAMETER (qpsumlve   = 10)
  PARAMETER (qpustar    = 11)
  PARAMETER (qptau      = 12)
  PARAMETER (qpfco2     = 13)
  PARAMETER (qpfco2webb = 14)
  PARAMETER (qpsumfco2  = 15)



  CHARACTER (LEN=9) :: qpname(nmaxphys)
  DATA qpname /'RhoSon  ',  &
      'RhoTc   ', 'Wnorot  ',  &
      'U_vect  ', 'U_dir   ',  &
      'HSonic  ', 'HTc     ',  &
      'LvEcov  ', 'LvEWebb ',  &
      'SumLvE  ', 'Ustar   ',  &
      'Tau     ', 'FCO2cov ',  &
      'FCO2Webb', 'SumFCO2 '/

  CHARACTER (LEN=9) :: qpaltn(nmaxphys)
  DATA qpaltn /'        ',  &
      '        ', '        ',  &
      'VectWind', 'DirFrom ',  &
      '        ', '        ',  &
      '        ', '        ',  &
      '        ', '        ',  &
      '        ', '        ',  &
      '        ', '        '/

  CHARACTER (LEN=10) :: upname(nmaxphys)
  DATA upname /'[kg/m^3]  ',  &
      '[kg/m^3]  ', '[m/s]     ',  &
      '[m/s]     ', '[degr.]   ',  &
      '[W/m^2]   ', '[W/m^2]   ',  &
      '[W/m^2]   ', '[W/m^2]   ',  &
      '[W/m^2]   ', '[m/s]     ',  &
      '[N/m^2]   ', '[kg/m^2/s]',  &
      '[kg/m^2/s]', '[kg/m^2/s]'/

  ! Constants to indicate diagnostics

  INTEGER :: qddelta, qdlock, qdhigh, qdlow, nmaxdiag
  PARAMETER(nmaxdiag  = 4) ! Maximum number of diagnostic flags

  PARAMETER (qddelta    = 1)
  PARAMETER (qdlock     = 2)
  PARAMETER (qdhigh     = 3)
  PARAMETER (qdlow      = 4)

  CHARACTER (LEN=9) :: qdname(nmaxdiag)
  DATA qdname /'DDelta  ',  &
      'DLock   ', 'DHigh   ',  &
      'DLow    '/

  CHARACTER (LEN=10) :: udname(nmaxdiag)
  DATA udname /'[-]      ',  &
      '[-]      ', '[-]      ',  &
      '[-]      '/


  ! Constants to indicate time output

  INTEGER :: ostdecdayb, ostdechrb, ostdecsecb,  &
      ostdecdaye, ostdechre, ostdecsece, nmaxost
  PARAMETER(nmaxost = 6)

  PARAMETER (ostdecdayb = 1)
  PARAMETER (ostdecdaye = 2)
  PARAMETER (ostdechrb  = 3)
  PARAMETER (ostdechre  = 4)
  PARAMETER (ostdecsecb = 5)
  PARAMETER (ostdecsece = 6)

  CHARACTER (LEN=9) :: qtname(nmaxost)
  DATA qtname /'DecDayB ',  &
      'DecDayE ', 'DecHourB',  &
      'DecHourE', 'DecSecB ',  &
      'DecSecE '/
  CHARACTER (LEN=10) :: utname(nmaxost)
  DATA utname /'[day]    ',  &
      '[day]    ', '[hr]     ',  &
      '[hr]     ', '[s]      ',  &
      '[s]      '/

  ! Constants used to indicate corrections

  INTEGER :: nmaxcorr
  INTEGER :: qcdetrend, qctilt, qcyaw, qcpitch, qcroll,  &
      qcpf, qcsonic, qco2,qcfreq, qcwebb, qcmean, qcplanf, qcblock

  PARAMETER(nmaxcorr   = 12)

  PARAMETER(qcdetrend  = 1)
  PARAMETER(qctilt     = 2)
  PARAMETER(qcyaw      = 3)
  PARAMETER(qcpitch    = 4)
  PARAMETER(qcroll     = 5)
  PARAMETER(qcpf       = 6)
  PARAMETER(qcsonic    = 7)
  PARAMETER(qco2       = 8)
  PARAMETER(qcfreq     = 9)
  PARAMETER(qcwebb     = 10)
  PARAMETER(qcmean     = 11)
  PARAMETER(qcblock    = 12)

  CHARACTER (LEN=8) :: corrname(nmaxcorr)
  DATA corrname /'detrend ',  &
      'tilt    ', 'yaw     ',  &
      'pitch   ', 'roll    ',  &
      'planfit ', 'sontemp ',  &
      'oxygen  ', 'freqresp',  &
      'webb    ', 'slowmean',  &
      'blockav '/


  ! Parameters that have to with corrections

  INTEGER :: nmaxcorrpar
  INTEGER :: qcpblock

  PARAMETER(nmaxcorrpar = 1)

  PARAMETER(qcpblock  = 1)

  CHARACTER (LEN=8) :: corrparname(nmaxcorrpar)
  DATA corrparname /'Nblock  '/


  ! Constants used to indicate output

  INTEGER :: nmaxos
  INTEGER :: osold, ostol, oscsv, osdiag, osvers
  PARAMETER(nmaxos   = 5)

  PARAMETER(osold   = 1)
  PARAMETER(ostol   = 2)
  PARAMETER(oscsv   = 3)
  PARAMETER(osdiag  = 4)
  PARAMETER(osvers  = 5)

  ! Constants to indicate settings for this experiment

  INTEGER :: qefreq, qepitchlim, qerolllim, qepreyaw,  &
      qeprepitch, qepreroll, qellimit, qeulimit, qestructsep, qepfvalid
  PARAMETER(nmaxexp   = 10)

  PARAMETER(qefreq      = 1)
  PARAMETER(qepitchlim  = 2)
  PARAMETER(qerolllim   = 3)
  PARAMETER(qepreyaw    = 4)
  PARAMETER(qeprepitch  = 5)
  PARAMETER(qepreroll   = 6)
  PARAMETER(qellimit    = 7)
  PARAMETER(qeulimit    = 8)
  PARAMETER(qestructsep = 9)
  PARAMETER(qepfvalid   = 10)



  ! Constants used for function types


  INTEGER :: normpoly,logpoly
  PARAMETER(normpoly = 1)
  PARAMETER(logpoly  = 2)

  ! Constants to characterize types of measurement apparatus, all starting
  ! with ''Ap''

  INTEGER :: apcsatsonic,aptcouple,apcampkrypton,appt100,appsychro,  &
      apson3dcal, apmierijlyma, aplicor7500, apkaijotr90,  &
      apkaijotr61, apgillsolent, apgenericsonic

  PARAMETER(apcsatsonic   = 1)
  PARAMETER(aptcouple     = 2)
  PARAMETER(apcampkrypton = 3)
  PARAMETER(appt100       = 4)
  PARAMETER(appsychro     = 5)
  PARAMETER(apson3dcal    = 6)
  PARAMETER(apmierijlyma  = 7)
  PARAMETER(aplicor7500   = 8)
  PARAMETER(apkaijotr90   = 9)
  PARAMETER(apkaijotr61   = 10)
  PARAMETER(apgillsolent  = 11)
  PARAMETER(apgenericsonic= 12)


  ! Number of calibration data for each apparatus type

  INTEGER :: apnqq(12)
  DATA apnqq /27,27,27,27,27,33,27,27,27,27,27,31/

  ! Constants to indicate calibration data, all starting with QQ

  INTEGER :: qqtype,qqident,qqgain,qqoffset,qqx,qqy,qqz,qqc0,qqc1,  &
      qqc2,qqc3,qqc4,qqc5,qqc6,qqpitch,qqyaw,qqroll,qqorder,qqfunc,  &
      qqpath,qqtime,qqext1,qqext2,qqext3,qqext4,qqext5,nqq,qqdelay,  &
      qqext6, qqext7, qqext8, qqext9, qqext10, qqext11

  PARAMETER(nqq      = 33) ! Maximum number of calibration coefficients

  PARAMETER(qqtype   =  1) ! Either of the ApXXXXXX numbers
  PARAMETER(qqident  =  2) ! True series-number of the apparatus
  PARAMETER(qqgain   =  3) ! Gain in this experiment
  PARAMETER(qqoffset =  4) ! Offset in this experiment
  PARAMETER(qqx      =  5) ! Absolute x-position of the focal point
  PARAMETER(qqy      =  6) ! Absolute y-position of the focal point
  PARAMETER(qqz      =  7) ! Absolute z-position of the focal point
  PARAMETER(qqc0     =  8) ! Zeroth order coefficient of calibration
  PARAMETER(qqc1     =  9) ! First order coefficient of calibration
  PARAMETER(qqc2     = 10) ! Second order coefficient of calibration
  PARAMETER(qqc3     = 11) ! Third order coefficient of calibration
  PARAMETER(qqc4     = 12) ! Fourth order coefficient of calibration
  PARAMETER(qqc5     = 13) ! Fifth order coefficient of calibration
  PARAMETER(qqc6     = 14) ! Sixth order coefficient of calibration
  PARAMETER(qqyaw    = 15) ! Yaw angle of apparatus relative to north
  PARAMETER(qqpitch  = 16) ! Pitch angle
  PARAMETER(qqroll   = 17) ! Roll angle
  PARAMETER(qqorder  = 18) ! Order of the calibration model
  PARAMETER(qqfunc   = 19) ! Type of fitfunction
  PARAMETER(qqpath   = 20) ! Path length over which sensor integrates
  PARAMETER(qqtime   = 21) ! Time constant
  PARAMETER(qqdelay  = 22) ! [ms] Delay between sampling and output
  PARAMETER(qqext1   = 23) ! Additional calibration coefficient
  PARAMETER(qqext2   = 24) ! Additional calibration coefficient
  PARAMETER(qqext3   = 25) ! Additional calibration coefficient
  PARAMETER(qqext4   = 26) ! Additional calibration coefficient
  PARAMETER(qqext5   = 27) ! Additional calibration coefficient
  PARAMETER(qqext6   = 28) ! Additional calibration coefficient
  PARAMETER(qqext7   = 29) ! Additional calibration coefficient
  PARAMETER(qqext8   = 30) ! Additional calibration coefficient
  PARAMETER(qqext9   = 31) ! Additional calibration coefficient
  PARAMETER(qqext10  = 32) ! Additional calibration coefficient
  PARAMETER(qqext11  = 33) ! Additional calibration coefficient

  REAL*8 dummy
  PARAMETER(dummy = -9999D0)


END MODULE parcnst
