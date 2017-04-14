!----------------------------------------------------------------------
module ec_default
!----------------------------------------------------------------------
!  code template to include default configuration file
!  as character variable at compile time
!
CHARACTER (LEN=1), PARAMETER:: new_line=CHAR(10)
CHARACTER (LEN=*), PARAMETER:: defaultconf = &
  '#'//char(10)// &
  '# Wuestebach configuration template 03/2011 -'//char(10)// &
  '#'//char(10)// &
  '#'//char(10)// &
  'DateBegin=%datebegin%'//char(10)// &
  'DateEnd=%dateend%'//char(10)// &
  '#'//char(10)// &
  'AvgInterval=1800'//char(10)// &
  '#'//char(10)// &
  '# directories'//char(10)// &
  'RawDir="./in"'//char(10)// &
  'DatDir="./work"'//char(10)// &
  'OutDir="./out"'//char(10)// &
  'Parmdir="."'//char(10)// &
  '#'//char(10)// &
  '#'//char(10)// &
  '# file names'//char(10)// &
  '# #RawFastData=%rawfastdata%'//char(10)// &
  '# #RawSlowData=%rawslowdata%'//char(10)// &
  '#'//char(10)// &
  'PlfIntName="inter-plfit.dat"'//char(10)// &
  'InterName="inter-ec.dat"'//char(10)// &
  'PlfName="planang.dat"'//char(10)// &
  'FluxName="ec-flux.dat"'//char(10)// &
  'QCOutName="qc-flux.dat"'//char(10)// &
  '#'//char(10)// &
  '# calibrations'//char(10)// &
  '# SonName="calib-csat3-01.conf"'//char(10)// &
  'Coupname=""'//char(10)// &
  '# HygName="calib-li7500-h2o-01.conf"'//char(10)// &
  '# CO2Name="calib-li7500-co2-01.conf"'//char(10)// &
  '#'//char(10)// &
  '# netcdf variable names'//char(10)// &
  'U_var="Ux"'//char(10)// &
  'V_var="Uy"'//char(10)// &
  'W_var="Uz"'//char(10)// &
  'Tsonic_var="Ts"'//char(10)// &
  'Humidity_var="h2o"'//char(10)// &
  'CO2_var="co2"'//char(10)// &
  'Hourmin_var="hour_min"'//char(10)// &
  'Doy_var="doy"'//char(10)// &
  'sec_var="sec"'//char(10)// &
  'diag_var="diag_csat"'//char(10)// &
  'agc_var="diag_irga"'//char(10)// &
  '#'//char(10)// &
  '#'//char(10)// &
  'fastfmt.U_col       =3'//char(10)// &
  'fastfmt.V_col       =4'//char(10)// &
  'fastfmt.W_col       =5'//char(10)// &
  'fastfmt.Tsonic_col  =8'//char(10)// &
  'fastfmt.Humidity_col=7'//char(10)// &
  'fastfmt.CO2_col     =6'//char(10)// &
  'fastfmt.Press_col   =9'//char(10)// &
  'fastfmt.diag_col    =10'//char(10)// &
  'fastfmt.agc_col     =11'//char(10)// &
  '#'//char(10)// &
  'slowfmt.Tref_col    =3'//char(10)// &
  'slowfmt.RelHum_col  =4'//char(10)// &
  'slowfmt.Pref_col    =6'//char(10)// &
  '#'//char(10)// &
  '#Par.DoIterate = T'//char(10)// &
  '#Par.MaxIter = 10'//char(10)// &
  '#'//char(10)// &
  '#QCdisable="spk res drp lim mom dis nst lag chr mad fws cot bet vst ftu ' // &
    'srv cmx & mnw itc exs fkm exe"'//char(10)// &
  'QCdisable=""'//char(10)// &
  '#PreOutFormat="NetCDF TOA5"'//char(10)// &
  'PreOutFormat="NetCDF"'//char(10)// &
  'Despiking="mad"'//char(10)// &
  '#Qflags="Campbell noirga"'//char(10)// &
  'Qflags=""'//char(10)// &
  'InstLatLon="50.5049,6.3309"'//char(10)// &
  'SourceArea="area.wald.dat"'//char(10)// &
  'Displacement="24.0"'//char(10)// &
  'ExcludeSector="343 360"'//char(10)// &
  'ExcludeSector="000 025"'//char(10)// &
  '#'//char(10)// &
  '# preprocessor setting'//char(10)// &
  '#'//char(10)// &
  '# slow reference consitency limits'//char(10)// &
  '#qcconf.limrrfl   = 0.'//char(10)// &
  '#qcconf.limrrfh   = 100.'//char(10)// &
  '#qcconf.limrtcl   = -30.'//char(10)// &
  '#qcconf.limrtch   = 50.'//char(10)// &
  '#qcconf.limrppl   = 750.'//char(10)// &
  '#qcconf.limrpph   = 1100.'//char(10)// &
  '# instrument flags'//char(10)// &
  '#qcconf.csatmask  = 61440 # bits that must me lo'//char(10)// &
  '#qcconf.irgamask  = 240   # bits that must be hi'//char(10)// &
  '#qcconf.agclimit  = 70.   # max acceptable auto-gain control value'//char(10)// &
  '# 1 spikes  (using window width L1)'//char(10)// &
  '#qcconf.L1        = 300. # in s'//char(10)// &
  '#qcconf.spth      = 3.5  # threshold in stdev'//char(10)// &
  '#qcconf.spin      = 0.2  # threshold increase in stdev per pass'//char(10)// &
  '#qcconf.spco      = 3    # max consecutive values regarded as spike'//char(10)// &
  '#qcconf.spcr      = 0.01 # acceptable fraction of spikes per interval'//char(10)// &
  '# 2 amplitude resolution'//char(10)// &
  '#qcconf.widampres = 1000 # window with'//char(10)// &
  '#qcconf.mxem      = 0.5  # acceptable fraction of empty bins in each win' // &
    'dow'//char(10)// &
  '# 3 dropouts'//char(10)// &
  '#qcconf.widdropout= 1000 # window with'//char(10)// &
  '#qcconf.maxcon1   = 0.10 # acceptable fraction of consec. values in one ' // &
    'bin (10-90%)'//char(10)// &
  '#qcconf.maxcon2   = 0.06 # acceptable fraction of consec. values in one ' // &
    'bin (<10,>90%)'//char(10)// &
  '# 4 absolute limits'//char(10)// &
  '#qcconf.limu      = 50.  # horizontal wind speed in m/s'//char(10)// &
  '#qcconf.limw      = 5.   # vertical wind speed in m/s'//char(10)// &
  '#qcconf.limtl     = -30. # minimum temperature in C'//char(10)// &
  '#qcconf.limth     = 50.  # maximum temperature in C'//char(10)// &
  '#qcconf.limql     = 0.   # minimum specific humidity in g/kg'//char(10)// &
  '#qcconf.limqh     = 30.  # maximum specific humidity in g/kg'//char(10)// &
  '#qcconf.limcl     = 30.  # minimum CO2 mixing ratio in umol/mol'//char(10)// &
  '#qcconf.limch     = 1000.# maximum CO2 mixing ratio in umol/mol'//char(10)// &
  '# 5 higher moments'//char(10)// &
  '#qcconf.maxskew_1 = 1.   # skewness treshold for soft flag'//char(10)// &
  '#qcconf.maxskew_2 = 2.   # skewness treshold for hard flag'//char(10)// &
  '#qcconf.minkurt_1 = 2.   # min kurtosis treshold for soft flag'//char(10)// &
  '#qcconf.maxkurt_1 = 5.   # max kurtosis treshold for soft flag'//char(10)// &
  '#qcconf.minkurt_2 = 1.   # min kurtosis treshold for hard flag'//char(10)// &
  '#qcconf.maxkurt_2 = 8.   # hard kurtosis treshold for hard flag'//char(10)// &
  '# 7 nonstationarity'//char(10)// &
  '#qcconf.minred    = 0.9  # min acceptable wind speed reduction (in 1)'//char(10)// &
  '#qcconf.maxrn     = 0.5  # max acceptable wind speed change (in 1)'//char(10)// &
  '# 8 lag correlation'//char(10)// &
  '#qcconf.L2        = 2.    # in s'//char(10)// &
  '# 9 change rate spikes'//char(10)// &
  '#qcconf.chr_u     = 5.   # max point-to-point change in horiz. wind (m/s' // &
    ')'//char(10)// &
  '#qcconf.chr_w     = 5.   # max point-to-point change in verti. wind (m/s' // &
    ')'//char(10)// &
  '#qcconf.chr_t     = 5.   # max point-to-point change in Temperature (K)'//char(10)// &
  '#qcconf.chrh2o    = 3.6  # max point-to-point change in h20 density (g/m' // &
    '^3)  (3.6 = 0.714 kg/m^3 *  5.E-3 mol/mol)'//char(10)// &
  '#qcconf.chrco2    = 20.  # max point-to-point change in co2 density (mg/' // &
    'm^3) (20. = 1.960 kg/m^3 * 10.E-6 mol/lol)'//char(10)// &
  '#qcconf.chrcr     = 0.01 # acceptable fraction of spikes per interval'//char(10)// &
  '# 10 mad spikes'//char(10)// &
  '#qcconf.mader     = 0    # 0th derivative = use data values'//char(10)// &
  '#qcconf.madth     = 10.38 #max median absolute deviation (mad 1.48 equal' // &
    's 1 sigma, 5.18= 1.48*3.5)'//char(10)// &
  '#qcconf.madcr     = 0.01 # acceptable fraction of spikes per interval'//char(10)// &
  '# 11 stationariry after Foken & Wichura'//char(10)// &
  '#qcconf.fwsub     = 6    # number of subrecords'//char(10)// &
  '#qcconf.fwlim1    = 0.30 # max acceptable difference average-mean covari' // &
    'ance (in 1)'//char(10)// &
  '#qcconf.fwlim2    = 0.75 # max acceptable difference average-mean covari' // &
    'ance (in 1)'//char(10)// &
  '# 12 stationarity from flux by linear trend'//char(10)// &
  '#qcconf.cotlimit  = 0.30 # max relative difference detrended minus block' // &
    '-mean covariance (in 1)'//char(10)// &
  '# 13 Higher moments compared to beta distribution'//char(10)// &
  '#qcconf.bettol    = 1.   # tolerance above which distrib is too leptocur' // &
    'tic'//char(10)// &
  '#qcconf.betdet    = 1.   # detrend (<>0) data before calculating moments'//char(10)// &
  '# 14 Stationarity of variance'//char(10)// &
  '#qcconf.vstlim    = 3.   # max relative variance change'//char(10)// &
  '#qcconf. 15 Turbulent fraction'//char(10)// &
  '#qcconf.Lf        = 75   # subwindow width in s'//char(10)// &
  '#qcconf.ftmin1    = 0.7  # min turbulent fraction (soft flag)'//char(10)// &
  '#qcconf.ftmin2    = 0.5  # min turbulent fraction (hard flag)'//char(10)// &
  '# 16 Surving values'//char(10)// &
  '#qcconf.msurv1    = 0.99 # minimum survivinig data (soft flag)'//char(10)// &
  '#qcconf.msurv2    = 0.90 # minimum survivinig data (hard flag)'//char(10)// &
  '#value representing nans in despiked output'//char(10)// &
  '#qcconf.spfill    = 1    # 1=interpolate spikes; 0=set spikes nan'//char(10)// &
  '#qcconf.outnan    = -9999.#'//char(10)// &
  '#'//char(10)// &
  '# turbulence processor settings'//char(10)// &
  '#'//char(10)// &
  'Par.FREQ = 20.   # ! [Hz] Sample frequency datalogger'//char(10)// &
  '#'//char(10)// &
  'Par.PitchLim = 30.   # ! [degree] Limit when Mean(W) is turned to zero'//char(10)// &
  'Par.RollLim = 30.   # ! [degree] Limit when Cov(V,W) is turned to zero'//char(10)// &
  '#'//char(10)// &
  'Par.PreYaw = 0.   # Fixed pitch angle for known tilt-correction'//char(10)// &
  'Par.PrePitch = 0.   # Fixed yaw angle for known tilt-correction'//char(10)// &
  'Par.PreRoll = 0.   # Fixed roll angle for known tilt-correction'//char(10)// &
  '#'//char(10)// &
  'Par.LLimit = 0.85   # ! Smallest acceptable freq-response corr. factor'//char(10)// &
  'Par.ULimit = 1.15   # ! Largest acceptable freq-response corr. factor'//char(10)// &
  '#'//char(10)// &
  'Par.DoCrMean = T   # ! Replace mean quantities by better estimates'//char(10)// &
  'Par.DoDetrend = T   # ! Correct data for linear trend'//char(10)// &
  'Par.DoSonic = T   # ! Correct sonic temperature for humidity'//char(10)// &
  'Par.DoTilt = F   # ! Perform true tilt-correction with known angles'//char(10)// &
  'Par.DoYaw = T   # ! Turn system such that Mean(V) --> 0'//char(10)// &
  'Par.DoPitch = F   # ! Turn system such that Mean(W) --> 0'//char(10)// &
  'Par.DoRoll = F   # ! Turn System such that Cov(W,V) --> 0'//char(10)// &
  'Par.DoFreq = T   # ! Correct for poor frequency response'//char(10)// &
  'Par.DoO2 = T   # ! Correct hygrometer for oxygen-sensitivity'//char(10)// &
  'Par.DoWebb = T   # ! Calculate mean velocity according to Webb'//char(10)// &
  'Par.DoStruct = T   # ! Calculate structure coefficients'//char(10)// &
  '#'//char(10)// &
  'Par.DoPrint = F   # ! Skip printing intermediate results or not?'//char(10)// &
  '#'//char(10)// &
  'Par.PRaw = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PCal = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PDetrend = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PIndep = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PTilt = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PYaw = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PPitch = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PRoll = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PSonic = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PO2 = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PFreq = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.PWebb = T   # Indicator if these intermediate results are wanted'//char(10)// &
  'Par.StructSep = 0.15   # separation (in m) used for calculation of struc' // &
    'ture parameters'//char(10)// &
  'Par.DoPF = T   # Do planar fit untilting (produce angles before with pla' // &
    'nang)'//char(10)// &
  'Par.PPF = T   # Print intermediate results after planar fit untilting'//char(10)// &
  'Par.PFValid = 0.99   # Fraction of valid samples required to include int' // &
    'erval in planar fit'//char(10)// &
  '#'//char(10)// &
  '# postprocessor settings'//char(10)// &
  '#'//char(10)// &
  '# i. mean vertical wind'//char(10)// &
  '#qcconf.wlimit1    0.1'//char(10)// &
  '#wlimit2    0.15'//char(10)// &
  '# ii. integr. turb. characteristics after Foken & Wichura'//char(10)// &
  '#qcconf.itclim1    0.3'//char(10)// &
  '#qcconf.itclim2    1.0'//char(10)// &
  '#qcconf.itchmin    10.'//char(10)// &
  '# iii. excluded sector wind direction'//char(10)// &
  '#          set in main configuration if needed'//char(10)// &
  '# iv. footprint model after Kormann & Meixner'//char(10)// &
  '#qcconf.minfoot    0.70'//char(10)// &
  '# iv. exessive error'//char(10)// &
  '#qcconf.Herrmin    15.'//char(10)// &
  '#qcconf.Herrfac    0.3'//char(10)// &
  '#qcconf.Eerrmin    15.'//char(10)// &
  '#qcconf.Eerrfac    0.3'//char(10)// &
  '#qcconf.Cerrmin    6.5E-8'//char(10)// &
  '#qcconf.Cerrfac    0.3'//char(10)// &
  '#qcconf.terrmin    0.05'//char(10)// &
  '#qcconf.terrfac    0.12'//char(10)// &
  '#'//char(10)// &
  '# flux-flag dependecies'//char(10)// &
  '#qcconf.flagrule   "tau ux__lim uy__lim uz__lim ux__srvh2 uy__srvh2 uz__' // &
    'srvh2 ux__fws uy__fws uz__mnwi1 uz__mnwh2 ux__exs ux__itc uz__itc"'//char(10)// &
  '#'//char(10)// &
  '#qcconf.flagrule   "h_0 ts__lim uz__lim ts__srvh2 uz__srvh2 ts__fws uz__' // &
    'mnwi1 uz__mnwh2 ux__exs uz__itc"'//char(10)// &
  '#'//char(10)// &
  '#qcconf.flagrule   "e_0 h2o_lim uz__lim h2o_srvh2 uz__srvh2 h2o_fws uz__' // &
    'mnwi1 uz__mnwh2 ux__exs uz__itc"'//char(10)// &
  '#'//char(10)// &
  '#qcconf.flagrule   "fc2 co2_lim uz__lim co2_srvh2 uz__srvh2 co2_fws uz__' // &
    'mnwi1 uz__mnwh2 ux__exs uz__itc"'//char(10)// &
  '#'//char(10)// &
  '#qcconf.interrule  "h_0ie_0 fc2ie_0"'//char(10)// &
  '#'//char(10)// &
  '#'//char(10)// &
  '# Calibrations'//char(10)// &
  '#'//char(10)// &
  '#CoupCal.Missing="ok"'//char(10)// &
  '#'//char(10)// &
  'SonCal.QQType = 1   # Either of the ApXXXXXX numbers'//char(10)// &
  'SonCal.QQIdent = 1698   # True series-number of the apparatus'//char(10)// &
  'SonCal.QQGain = 1   # Gain in this experiment'//char(10)// &
  'SonCal.QQOffset = 0   # Offset in this experiment'//char(10)// &
  'SonCal.QQX = 0   # Absolute x-position of the focal point'//char(10)// &
  'SonCal.QQY = -1.00   # Absolute y-position of the focal point'//char(10)// &
  'SonCal.QQZ = 38.0   # [m] Absolute z-position of the focal point'//char(10)// &
  'SonCal.QQC0 = 0   # Zeroth order coefficient of calibration'//char(10)// &
  'SonCal.QQC1 = 1   # First order coefficient of calibration'//char(10)// &
  'SonCal.QQC2 = 0   # Second order coefficient of calibration'//char(10)// &
  'SonCal.QQC3 = 0   # Third order coefficient of calibration'//char(10)// &
  'SonCal.QQC4 = 0   # Fourth order coefficient of calibration'//char(10)// &
  'SonCal.QQC5 = 0   # Fifth order coefficient of calibration'//char(10)// &
  'SonCal.QQC6 = 0   # Sixth order coefficient of calibration'//char(10)// &
  'SonCal.QQYaw = 182   # [degree] Yaw angle of apparatus relative to north'//char(10)// &
  'SonCal.QQPitch = 0   # Pitch angle'//char(10)// &
  'SonCal.QQRoll = 0   # Roll angle'//char(10)// &
  'SonCal.QQOrder = 1   # Order of the calibration model'//char(10)// &
  'SonCal.QQFunc = 1   # Type of fitfunction'//char(10)// &
  'SonCal.QQPath = 0.1   # [m] Path length over which sensor integrates'//char(10)// &
  'SonCal.QQTime = 0   # Time constant'//char(10)// &
  'SonCal.QQDelay = 0   # [ms] Delay of this apparatus'//char(10)// &
  'SonCal.QQExt1 = 0   # Factor for conversion of sonic temperature signal'//char(10)// &
  'SonCal.QQExt2 = 1   # Multiplication factor for sonic temperature due to' // &
    ' path length'//char(10)// &
  'SonCal.QQExt3 = 0.0   # [m] distance w-u'//char(10)// &
  'SonCal.QQExt4 = 0.1   # [m] path length sonic T'//char(10)// &
  'SonCal.QQExt5 = 0   # Additional calibration coefficient'//char(10)// &
  '#'//char(10)// &
  'HygCal.QQType = 8   # Either of the ApXXXXXX numbers'//char(10)// &
  'HygCal.QQIdent = 1586   # True series-number of the apparatus'//char(10)// &
  'HygCal.QQGain = 1000   # Gain in this experiment'//char(10)// &
  'HygCal.QQOffset = 0   # Offset in this experiment'//char(10)// &
  'HygCal.QQX = 0   # Absolute x-position of the focal point'//char(10)// &
  'HygCal.QQY = -0.85   # Absolute y-position of the focal point'//char(10)// &
  'HygCal.QQZ = 38.0   # [m] Absolute z-position of the focal point'//char(10)// &
  'HygCal.QQC0 = 0   # Zeroth order coefficient of calibration'//char(10)// &
  'HygCal.QQC1 = 1   # First order coefficient of calibration'//char(10)// &
  'HygCal.QQC2 = 0   # Second order coefficient of calibration'//char(10)// &
  'HygCal.QQC3 = 0   # Third order coefficient of calibration'//char(10)// &
  'HygCal.QQC4 = 0   # Fourth order coefficient of calibration'//char(10)// &
  'HygCal.QQC5 = 0   # Fifth order coefficient of calibration'//char(10)// &
  'HygCal.QQC6 = 0   # Sixth order coefficient of calibration'//char(10)// &
  'HygCal.QQYaw = 270   # [degree] Yaw angle of apparatus relative to north'//char(10)// &
  'HygCal.QQPitch = 45   # Pitch angle'//char(10)// &
  'HygCal.QQRoll = 0   # Roll angle'//char(10)// &
  'HygCal.QQOrder = 1   # Order of the calibration model'//char(10)// &
  'HygCal.QQFunc = 1   # Type of fitfunction'//char(10)// &
  'HygCal.QQPath = 0.1   # [m] Path length over which sensor integrates'//char(10)// &
  'HygCal.QQTime = 0   # Time constant'//char(10)// &
  'HygCal.QQDelay = 0   # [ms] Delay of this apparatus'//char(10)// &
  'HygCal.QQExt1 = 0   # Factor for conversion of sonic temperature signal'//char(10)// &
  'HygCal.QQExt2 = 1   # Multiplication factor for sonic temperature due to' // &
    ' path length'//char(10)// &
  'HygCal.QQExt3 = 0.0   # [m] distance w-u'//char(10)// &
  'HygCal.QQExt4 = 0.1   # [m] path length sonic T'//char(10)// &
  'HygCal.QQExt5 = 0   # Additional calibration coefficient'//char(10)// &
  '#'//char(10)// &
  'Co2Cal.QQType = 8   # Either of the ApXXXXXX numbers'//char(10)// &
  'Co2Cal.QQIdent = 1586   # True series-number of the apparatus'//char(10)// &
  'Co2Cal.QQGain = 1000000   # Gain in this experiment'//char(10)// &
  'Co2Cal.QQOffset = 0   # Offset in this experiment'//char(10)// &
  'Co2Cal.QQX = 0   # Absolute x-position of the focal point'//char(10)// &
  'Co2Cal.QQY = -0.85   # Absolute y-position of the focal point'//char(10)// &
  'Co2Cal.QQZ = 38.0   # [m] Absolute z-position of the focal point'//char(10)// &
  'Co2Cal.QQC0 = 0   # Zeroth order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC1 = 1   # First order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC2 = 0   # Second order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC3 = 0   # Third order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC4 = 0   # Fourth order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC5 = 0   # Fifth order coefficient of calibration'//char(10)// &
  'Co2Cal.QQC6 = 0   # Sixth order coefficient of calibration'//char(10)// &
  'Co2Cal.QQYaw = 270   # [degree] Yaw angle of apparatus relative to north'//char(10)// &
  'Co2Cal.QQPitch = 45   # Pitch angle'//char(10)// &
  'Co2Cal.QQRoll = 0   # Roll angle'//char(10)// &
  'Co2Cal.QQOrder = 1   # Order of the calibration model'//char(10)// &
  'Co2Cal.QQFunc = 1   # Type of fitfunction'//char(10)// &
  'Co2Cal.QQPath = 0.1   # [m] Path length over which sensor integrates'//char(10)// &
  'Co2Cal.QQTime = 0   # Time constant'//char(10)// &
  'Co2Cal.QQDelay = 0   # [ms] Delay of this apparatus'//char(10)// &
  'Co2Cal.QQExt1 = 0   # Factor for conversion of sonic temperature signal'//char(10)// &
  'Co2Cal.QQExt2 = 1   # Multiplication factor for sonic temperature due to' // &
    ' path length'//char(10)// &
  'Co2Cal.QQExt3 = 0.0   # [m] distance w-u'//char(10)// &
  'Co2Cal.QQExt4 = 0.1   # [m] path length sonic T'//char(10)// &
  'Co2Cal.QQExt5 = 0   # Additional calibration coefficient'//char(10)// &
  '#'//char(10)// &
  ''
!----------------------------------------------------------------------
end module ec_default
