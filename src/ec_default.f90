!----------------------------------------------------------------------
module ec_default
!----------------------------------------------------------------------
!  code template to include default configuration file
!  as character variable at compile time
!
CHARACTER (LEN=1), PARAMETER:: newline=CHAR(10)
CHARACTER (LEN=*), PARAMETER:: defaultconf = &
  '########################################'//newline// &
  '#'//newline// &
  '# ec-frame default configuration'//newline// &
  '#'//newline// &
  '########################################'//newline// &
  '#'//newline// &
  '# configuration file name'//newline// &
  'ConfName="current.conf"'//newline// &
  '#'//newline// &
  '# input data file names (no default)'//newline// &
  'RawDir="." # directory where to find data files'//newline// &
  '# space-separated list of files in RAwDir (or glob patterns)'//newline// &
  'RawFastData="*ts*"'//newline// &
  'RawSlowData="*rpv*"'//newline// &
  '#'//newline// &
  '# averaging intervals'//newline// &
  'AvgInterval=1800 # averaging interval in s'//newline// &
  'PlfitInterval=7 # planar-fit interval in days'//newline// &
  '#'//newline// &
  '# time period to process (empty string = automatic)'//newline// &
  'DateBegin="" # YYYY/MM/DD hh:mm:ss'//newline// &
  'DateEnd="" # YYYY/MM/DD hh:mm:ss'//newline// &
  '#'//newline// &
  '# output files'//newline// &
  'OutDir="." # directory where the output will be written'//newline// &
  'FluxName="ec-flux.dat"'//newline// &
  'QCOutName="qc-flux.dat"'//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '#  format of input files'//newline// &
  '#  (order of columns)'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  'fastfmt.U_col       =3'//newline// &
  'fastfmt.V_col       =4'//newline// &
  'fastfmt.W_col       =5'//newline// &
  'fastfmt.Tsonic_col  =8'//newline// &
  'fastfmt.Tcouple_col =0'//newline// &
  'fastfmt.Humidity_col=7'//newline// &
  'fastfmt.CO2_col     =6'//newline// &
  'fastfmt.Press_col   =9'//newline// &
  'fastfmt.diag_col    =10'//newline// &
  'fastfmt.agc_col     =11'//newline// &
  '#'//newline// &
  'slowfmt.Tref_col    =3'//newline// &
  'slowfmt.RelHum_col  =4'//newline// &
  'slowfmt.Pref_col    =6'//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '#  internal settings'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  '# directories'//newline// &
  'ExeDir='//newline// &
  'DatDir="./work"'//newline// &
  'Parmdir="."'//newline// &
  '#'//newline// &
  '# file names'//newline// &
  'ec_pre="ec_pre"'//newline// &
  'ec_fit="planang"'//newline// &
  'ec_calc="ec_ncdf"'//newline// &
  'ec_post="ec_post"'//newline// &
  'PlfIntName="inter-plfit.dat"'//newline// &
  'InterName="inter-ec.dat"'//newline// &
  'PlfName="planang.dat"'//newline// &
  '#'//newline// &
  '# netcdf variable names'//newline// &
  'U_var="Ux"'//newline// &
  'V_var="Uy"'//newline// &
  'W_var="Uz"'//newline// &
  'Tsonic_var="Ts"'//newline// &
  'Tcouple_var="Tc"'//newline// &
  'Humidity_var="h2o"'//newline// &
  'CO2_var="co2"'//newline// &
  'Hourmin_var="hour_min"'//newline// &
  'Doy_var="doy"'//newline// &
  'sec_var="sec"'//newline// &
  'diag_var="diag_csat"'//newline// &
  'agc_var="diag_irga"'//newline// &
  '#'//newline// &
  '#'//newline// &
  '#QCdisable="spk res drp lim mom dis nst lag chr mad fws cot bet vst ftu ' // &
    'srv cmx & mnw itc exs fkm exe"'//newline// &
  'QCdisable=""'//newline// &
  '#PreOutFormat="NetCDF TOA5"'//newline// &
  'PreOutFormat="NetCDF"'//newline// &
  'Despiking="mad"'//newline// &
  '#Qflags="Campbell noirga"'//newline// &
  'Qflags=""'//newline// &
  'InstLatLon="50.5049,6.3309"'//newline// &
  'SourceArea="area.wald.dat"'//newline// &
  'Displacement="24.0"'//newline// &
  'ExcludeSector='//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '# preprocessor setting'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  '# slow reference consitency limits'//newline// &
  'qcconf.limrrfl   = 0.'//newline// &
  'qcconf.limrrfh   = 100.'//newline// &
  'qcconf.limrtcl   = -30.'//newline// &
  'qcconf.limrtch   = 50.'//newline// &
  'qcconf.limrppl   = 750.'//newline// &
  'qcconf.limrpph   = 1100.'//newline// &
  '# instrument flags'//newline// &
  'qcconf.csatmask  = 61440 # bits that must me lo'//newline// &
  'qcconf.irgamask  = 240   # bits that must be hi'//newline// &
  'qcconf.agclimit  = 70.   # max acceptable auto-gain control value'//newline// &
  '# 1 spikes  (using window width L1)'//newline// &
  'qcconf.L1        = 300. # in s'//newline// &
  'qcconf.spth      = 3.5  # threshold in stdev'//newline// &
  'qcconf.spin      = 0.2  # threshold increase in stdev per pass'//newline// &
  'qcconf.spco      = 3    # max consecutive values regarded as spike'//newline// &
  'qcconf.spcr      = 0.01 # acceptable fraction of spikes per interval'//newline// &
  '# 2 amplitude resolution'//newline// &
  'qcconf.widampres = 1000 # window with'//newline// &
  'qcconf.mxem      = 0.5  # acceptable fraction of empty bins in each wind' // &
    'ow'//newline// &
  '# 3 dropouts'//newline// &
  'qcconf.widdropout= 1000 # window with'//newline// &
  'qcconf.maxcon1   = 0.10 # acceptable fraction of consec. values in one b' // &
    'in (10-90%)'//newline// &
  'qcconf.maxcon2   = 0.06 # acceptable fraction of consec. values in one b' // &
    'in (<10,>90%)'//newline// &
  '# 4 absolute limits'//newline// &
  'qcconf.limu      = 50.  # horizontal wind speed in m/s'//newline// &
  'qcconf.limw      = 5.   # vertical wind speed in m/s'//newline// &
  'qcconf.limtl     = -30. # minimum temperature in C'//newline// &
  'qcconf.limth     = 50.  # maximum temperature in C'//newline// &
  'qcconf.limql     = 0.   # minimum specific humidity in g/kg'//newline// &
  'qcconf.limqh     = 30.  # maximum specific humidity in g/kg'//newline// &
  'qcconf.limcl     = 30.  # minimum CO2 mixing ratio in umol/mol'//newline// &
  'qcconf.limch     = 1000.# maximum CO2 mixing ratio in umol/mol'//newline// &
  '# 5 higher moments'//newline// &
  'qcconf.maxskew_1 = 1.   # skewness treshold for soft flag'//newline// &
  'qcconf.maxskew_2 = 2.   # skewness treshold for hard flag'//newline// &
  'qcconf.minkurt_1 = 2.   # min kurtosis treshold for soft flag'//newline// &
  'qcconf.maxkurt_1 = 5.   # max kurtosis treshold for soft flag'//newline// &
  'qcconf.minkurt_2 = 1.   # min kurtosis treshold for hard flag'//newline// &
  'qcconf.maxkurt_2 = 8.   # hard kurtosis treshold for hard flag'//newline// &
  '# 7 nonstationarity'//newline// &
  'qcconf.minred    = 0.9  # min acceptable wind speed reduction (in 1)'//newline// &
  'qcconf.maxrn     = 0.5  # max acceptable wind speed change (in 1)'//newline// &
  '# 8 lag correlation'//newline// &
  'qcconf.L2        = 2.    # in s'//newline// &
  '# 9 change rate spikes'//newline// &
  'qcconf.chr_u     = 5.   # max point-to-point change in horiz. wind (m/s)'//newline// &
  'qcconf.chr_w     = 5.   # max point-to-point change in verti. wind (m/s)'//newline// &
  'qcconf.chr_t     = 5.   # max point-to-point change in Temperature (K)'//newline// &
  'qcconf.chrh2o    = 3.6  # max point-to-point change in h20 density (g/m^' // &
    '3)  (3.6 = 0.714 kg/m^3 *  5.E-3 mol/mol)'//newline// &
  'qcconf.chrco2    = 20.  # max point-to-point change in co2 density (mg/m' // &
    '^3) (20. = 1.960 kg/m^3 * 10.E-6 mol/lol)'//newline// &
  'qcconf.chrcr     = 0.01 # acceptable fraction of spikes per interval'//newline// &
  '# 10 mad spikes'//newline// &
  'qcconf.mader     = 0    # 0th derivative = use data values'//newline// &
  'qcconf.madth     = 10.38 #max median absolute deviation (mad 1.48 equals' // &
    ' 1 sigma, 5.18= 1.48*3.5)'//newline// &
  'qcconf.madcr     = 0.01 # acceptable fraction of spikes per interval'//newline// &
  '# 11 stationariry after Foken & Wichura'//newline// &
  'qcconf.fwsub     = 6    # number of subrecords'//newline// &
  'qcconf.fwlim1    = 0.30 # max acceptable difference average-mean covaria' // &
    'nce (in 1)'//newline// &
  'qcconf.fwlim2    = 0.75 # max acceptable difference average-mean covaria' // &
    'nce (in 1)'//newline// &
  '# 12 stationarity from flux by linear trend'//newline// &
  'qcconf.cotlimit  = 0.30 # max relative difference detrended minus block-' // &
    'mean covariance (in 1)'//newline// &
  '# 13 Higher moments compared to beta distribution'//newline// &
  'qcconf.bettol    = 1.   # tolerance above which distrib is too leptocurt' // &
    'ic'//newline// &
  'qcconf.betdet    = 1.   # detrend (<>0) data before calculating moments'//newline// &
  '# 14 Stationarity of variance'//newline// &
  'qcconf.vstlim    = 3.   # max relative variance change'//newline// &
  '# 15 Turbulent fraction'//newline// &
  'qcconf.Lf        = 75   # subwindow width in s'//newline// &
  'qcconf.ftmin1    = 0.7  # min turbulent fraction (soft flag)'//newline// &
  'qcconf.ftmin2    = 0.5  # min turbulent fraction (hard flag)'//newline// &
  '# 16 Surving values'//newline// &
  'qcconf.msurv1    = 0.99 # minimum survivinig data (soft flag)'//newline// &
  'qcconf.msurv2    = 0.90 # minimum survivinig data (hard flag)'//newline// &
  '#value representing nans in despiked output'//newline// &
  'qcconf.spfill    = 1    # 1=interpolate spikes; 0=set spikes nan'//newline// &
  'qcconf.outnan    = -9999.#'//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '# turbulence processor settings'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  '#'//newline// &
  'Par.DoIterate = T'//newline// &
  'Par.MaxIter = 10'//newline// &
  '#'//newline// &
  'Par.FREQ = 20.   # ! [Hz] Sample frequency datalogger'//newline// &
  '#'//newline// &
  'Par.PitchLim = 30.   # ! [degree] Limit when Mean(W) is turned to zero'//newline// &
  'Par.RollLim = 30.   # ! [degree] Limit when Cov(V,W) is turned to zero'//newline// &
  '#'//newline// &
  'Par.PreYaw = 0.   # Fixed pitch angle for known tilt-correction'//newline// &
  'Par.PrePitch = 0.   # Fixed yaw angle for known tilt-correction'//newline// &
  'Par.PreRoll = 0.   # Fixed roll angle for known tilt-correction'//newline// &
  '#'//newline// &
  'Par.LLimit = 0.85   # ! Smallest acceptable freq-response corr. factor'//newline// &
  'Par.ULimit = 1.15   # ! Largest acceptable freq-response corr. factor'//newline// &
  '#'//newline// &
  'Par.DoCrMean = T   # ! Replace mean quantities by better estimates'//newline// &
  'Par.DoDetrend = T   # ! Correct data for linear trend'//newline// &
  'Par.DoSonic = T   # ! Correct sonic temperature for humidity'//newline// &
  'Par.DoTilt = F   # ! Perform true tilt-correction with known angles'//newline// &
  'Par.DoYaw = T   # ! Turn system such that Mean(V) --> 0'//newline// &
  'Par.DoPitch = F   # ! Turn system such that Mean(W) --> 0'//newline// &
  'Par.DoRoll = F   # ! Turn System such that Cov(W,V) --> 0'//newline// &
  'Par.DoFreq = T   # ! Correct for poor frequency response'//newline// &
  'Par.DoO2 = T   # ! Correct hygrometer for oxygen-sensitivity'//newline// &
  'Par.DoWebb = T   # ! Calculate mean velocity according to Webb'//newline// &
  'Par.DoStruct = T   # ! Calculate structure coefficients'//newline// &
  '#'//newline// &
  'Par.DoPrint = F   # ! Skip printing intermediate results or not?'//newline// &
  '#'//newline// &
  'Par.PRaw = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PCal = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PDetrend = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PIndep = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PTilt = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PYaw = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PPitch = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PRoll = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PSonic = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PO2 = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PFreq = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.PWebb = T   # Indicator if these intermediate results are wanted'//newline// &
  'Par.StructSep = 0.15   # separation (in m) used for calculation of struc' // &
    'ture parameters'//newline// &
  'Par.DoPF = T   # Do planar fit untilting (produce angles before with pla' // &
    'nang)'//newline// &
  'Par.PPF = T   # Print intermediate results after planar fit untilting'//newline// &
  'Par.PFValid = 0.99   # Fraction of valid samples required to include int' // &
    'erval in planar fit'//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '# postprocessor settings'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  '# i. mean vertical wind'//newline// &
  'qcconf.wlimit1   = 0.1'//newline// &
  'qcconf.wlimit2   = 0.15'//newline// &
  '# ii. integr. turb. characteristics after Foken & Wichura'//newline// &
  'qcconf.itclim1   = 0.3'//newline// &
  'qcconf.itclim2   = 1.0'//newline// &
  'qcconf.itchmin   = 10.'//newline// &
  '# iii. excluded sector wind direction'//newline// &
  '#          set in main configuration if needed'//newline// &
  '# iv. footprint model after Kormann & Meixner'//newline// &
  'qcconf.minfoot   = 0.70'//newline// &
  '# iv. exessive error'//newline// &
  'qcconf.Herrmin   = 15.'//newline// &
  'qcconf.Herrfac   = 0.3'//newline// &
  'qcconf.Eerrmin   = 15.'//newline// &
  'qcconf.Eerrfac   = 0.3'//newline// &
  'qcconf.Cerrmin   = 6.5E-8'//newline// &
  'qcconf.Cerrfac   = 0.3'//newline// &
  'qcconf.terrmin   = 0.05'//newline// &
  'qcconf.terrfac   = 0.12'//newline// &
  '#'//newline// &
  '# flux-flag dependecies'//newline// &
  'qcconf.flag_tau = "ux__lim uy__lim uz__lim ux__srvh2 uy__srvh2 uz__srvh2' // &
    ' ux__fws uy__fws uz__mnwi1 uz__mnwh2 ux__exs ux__itc uz__itc"'//newline// &
  'qcconf.flag_h_0 = "ts__lim uz__lim ts__srvh2 uz__srvh2 ts__fws uz__mnwi1' // &
    ' uz__mnwh2 ux__exs uz__itc"'//newline// &
  'qcconf.flag_e_0 = "h2o_lim uz__lim h2o_srvh2 uz__srvh2 h2o_fws uz__mnwi1' // &
    ' uz__mnwh2 ux__exs uz__itc"'//newline// &
  'qcconf.flag_fc2 = "co2_lim uz__lim co2_srvh2 uz__srvh2 co2_fws uz__mnwi1' // &
    ' uz__mnwh2 ux__exs uz__itc"'//newline// &
  '#'//newline// &
  'qcconf.interrule = "h_0ie_0 fc2ie_0"'//newline// &
  '#'//newline// &
  '#'//newline// &
  '#---------------------------------------'//newline// &
  '# Calibrations'//newline// &
  '#---------------------------------------'//newline// &
  '#'//newline// &
  '# external calibration files'//newline// &
  '# SonName="calib-sonic.conf"'//newline// &
  '# Coupname="calib-thermo.conf"'//newline// &
  '# HygName="calib-hygro-h2o.conf"'//newline// &
  '# CO2Name="calib-hygro-co2.conf"'//newline// &
  '#'//newline// &
  '#'//newline// &
  'SonCal.QQType = 1    # Either of the ApXXXXXX numbers'//newline// &
  'SonCal.QQIdent = 0   # True series-number of the apparatus'//newline// &
  'SonCal.QQGain = 1    # Gain in this experiment'//newline// &
  'SonCal.QQOffset = 0  # Offset in this experiment'//newline// &
  'SonCal.QQX = 0       # Absolute x-position of the focal point'//newline// &
  'SonCal.QQY = 0       # Absolute y-position of the focal point'//newline// &
  'SonCal.QQZ = 2.0     # [m] Absolute z-position of the focal point'//newline// &
  'SonCal.QQC0 = 0      # unused'//newline// &
  'SonCal.QQC1 = 0      # unused'//newline// &
  'SonCal.QQC2 = 0      # unused'//newline// &
  'SonCal.QQC3 = 0      # unused'//newline// &
  'SonCal.QQC4 = 0      # unused'//newline// &
  'SonCal.QQC5 = 0      # unused'//newline// &
  'SonCal.QQC6 = 0      # unused'//newline// &
  'SonCal.QQYaw = 0     # [degree] Yaw angle of apparatus relative to north'//newline// &
  'SonCal.QQPitch = 0   # Pitch angle'//newline// &
  'SonCal.QQRoll = 0    # Roll angle'//newline// &
  'SonCal.QQOrder = 0   # unused'//newline// &
  'SonCal.QQFunc = 0    # unused'//newline// &
  'SonCal.QQPath = 0.1  # [m] Path length over which sensor integrates'//newline// &
  'SonCal.QQTime = 0    # unused'//newline// &
  'SonCal.QQDelay = 0   # [ms] Delay of this apparatus'//newline// &
  'SonCal.QQExt1 = 0    # unused ? Factor for conversion of sonic temperatu' // &
    're signal'//newline// &
  'SonCal.QQExt2 = 1    # unused ? Multiplication factor for sonic temperat' // &
    'ure due to path length'//newline// &
  'SonCal.QQExt3 = 0.0  # [m] distance w-u'//newline// &
  'SonCal.QQExt4 = 0.1  # [m] path length sonic T'//newline// &
  'SonCal.QQExt5 = 0    # Additional calibration coefficient'//newline// &
  '#SonCal.QQExt6 = 0    # Additional calibration coefficient'//newline// &
  '#SonCal.QQExt7 = 0    # Additional calibration coefficient'//newline// &
  '#SonCal.QQExt8 = 0    # Additional calibration coefficient'//newline// &
  '#SonCal.QQExt9 = 0    # Additional calibration coefficient'//newline// &
  '#SonCal.QQExt10 = 0   # Additional calibration coefficient (Only QQType=' // &
    '6)'//newline// &
  '#SonCal.QQExt11 = 0   # Additional calibration coefficient (Only QQType=' // &
    '6)'//newline// &
  '#'//newline// &
  'CoupCal.QQType = 0   # Either of the ApXXXXXX numbers'//newline// &
  'CoupCal.QQIdent = 0  # True series-number of the apparatus'//newline// &
  'CoupCal.QQGain = 1   # Gain in this experiment'//newline// &
  'CoupCal.QQOffset = 0 # Offset in this experiment'//newline// &
  'CoupCal.QQX = 0      # Absolute x-position of the focal point'//newline// &
  'CoupCal.QQY = 0      # Absolute y-position of the focal point'//newline// &
  'CoupCal.QQZ = 2.0    # [m] Absolute z-position of the focal point'//newline// &
  'CoupCal.QQC0 = 0     # Zeroth order coefficient of calibration'//newline// &
  'CoupCal.QQC1 = 1     # First order coefficient of calibration'//newline// &
  'CoupCal.QQC2 = 0     # Second order coefficient of calibration'//newline// &
  'CoupCal.QQC3 = 0     # Third order coefficient of calibration'//newline// &
  'CoupCal.QQC4 = 0     # Fourth order coefficient of calibration'//newline// &
  'CoupCal.QQC5 = 0     # Fifth order coefficient of calibration'//newline// &
  'CoupCal.QQC6 = 0     # Sixth order coefficient of calibration'//newline// &
  'CoupCal.QQYaw = 0    # unused'//newline// &
  'CoupCal.QQPitch = 0  # unused'//newline// &
  'CoupCal.QQRoll = 0   # unused'//newline// &
  'CoupCal.QQOrder = 1  # Order of the calibration model'//newline// &
  'CoupCal.QQFunc = 1   # Type of fitfunction'//newline// &
  'CoupCal.QQPath = 0   # unused'//newline// &
  'CoupCal.QQTime = 0   # Time constant'//newline// &
  'CoupCal.QQDelay = 0  # [ms] Delay of this apparatus'//newline// &
  'CoupCal.QQExt1 = 0   # unused'//newline// &
  'CoupCal.QQExt2 = 0   # unused'//newline// &
  'CoupCal.QQExt3 = 0   # unused'//newline// &
  'CoupCal.QQExt4 = 0   # unused'//newline// &
  'CoupCal.QQExt5 = 0   # unused'//newline// &
  '#'//newline// &
  'HygCal.QQType = 8    # Either of the ApXXXXXX numbers'//newline// &
  'HygCal.QQIdent = 0   # True series-number of the apparatus'//newline// &
  'HygCal.QQGain = 1000 # Gain in this experiment'//newline// &
  'HygCal.QQOffset = 0  # Offset in this experiment'//newline// &
  'HygCal.QQX = 0       # Absolute x-position of the focal point'//newline// &
  'HygCal.QQY = 0       # Absolute y-position of the focal point'//newline// &
  'HygCal.QQZ = 2.0     # [m] Absolute z-position of the focal point'//newline// &
  'HygCal.QQC0 = 0      # Zeroth order coefficient of calibration'//newline// &
  'HygCal.QQC1 = 1      # First order coefficient of calibration'//newline// &
  'HygCal.QQC2 = 0      # Second order coefficient of calibration'//newline// &
  'HygCal.QQC3 = 0      # Third order coefficient of calibration'//newline// &
  'HygCal.QQC4 = 0      # Fourth order coefficient of calibration'//newline// &
  'HygCal.QQC5 = 0      # Fifth order coefficient of calibration'//newline// &
  'HygCal.QQC6 = 0      # Sixth order coefficient of calibration'//newline// &
  'HygCal.QQYaw = 0     # unused'//newline// &
  'HygCal.QQPitch = 0   # unused'//newline// &
  'HygCal.QQRoll = 0    # unused'//newline// &
  'HygCal.QQOrder = 1   # Order of the calibration model'//newline// &
  'HygCal.QQFunc = 1    # Type of fitfunction'//newline// &
  'HygCal.QQPath = 0.1  # [m] Path length over which sensor integrates'//newline// &
  'HygCal.QQTime = 0    # unused'//newline// &
  'HygCal.QQDelay = 0   # [ms] Delay of this apparatus'//newline// &
  'HygCal.QQExt1 = 0    # unused'//newline// &
  'HygCal.QQExt2 =      # unused'//newline// &
  'HygCal.QQExt3 = 0    # unused'//newline// &
  'HygCal.QQExt4 = 0    # unused'//newline// &
  'HygCal.QQExt5 = 0    # unused'//newline// &
  '#'//newline// &
  'Co2Cal.QQType = 8    # Either of the ApXXXXXX numbers'//newline// &
  'Co2Cal.QQIdent = 0   # True series-number of the apparatus'//newline// &
  'Co2Cal.QQGain = 1000000   # Gain in this experiment'//newline// &
  'Co2Cal.QQOffset = 0  # Offset in this experiment'//newline// &
  'Co2Cal.QQX = 0       # Absolute x-position of the focal point'//newline// &
  'Co2Cal.QQY = 0       # Absolute y-position of the focal point'//newline// &
  'Co2Cal.QQZ = 2.0     # [m] Absolute z-position of the focal point'//newline// &
  'Co2Cal.QQC0 = 0      # Zeroth order coefficient of calibration'//newline// &
  'Co2Cal.QQC1 = 1      # First order coefficient of calibration'//newline// &
  'Co2Cal.QQC2 = 0      # Second order coefficient of calibration'//newline// &
  'Co2Cal.QQC3 = 0      # Third order coefficient of calibration'//newline// &
  'Co2Cal.QQC4 = 0      # Fourth order coefficient of calibration'//newline// &
  'Co2Cal.QQC5 = 0      # Fifth order coefficient of calibration'//newline// &
  'Co2Cal.QQC6 = 0      # Sixth order coefficient of calibration'//newline// &
  'Co2Cal.QQYaw = 0     # unused'//newline// &
  'Co2Cal.QQPitch = 0   # unused'//newline// &
  'Co2Cal.QQRoll = 0    # unused'//newline// &
  'Co2Cal.QQOrder = 1   # Order of the calibration model'//newline// &
  'Co2Cal.QQFunc = 1    # Type of fitfunction'//newline// &
  'Co2Cal.QQPath = 0.1  # [m] Path length over which sensor integrates'//newline// &
  'Co2Cal.QQTime = 0    # unused'//newline// &
  'Co2Cal.QQDelay = 0   # [ms] Delay of this apparatus'//newline// &
  'Co2Cal.QQExt1 = 0    # unused'//newline// &
  'Co2Cal.QQExt2 = 0    # unused'//newline// &
  'Co2Cal.QQExt3 = 0    # unused'//newline// &
  'Co2Cal.QQExt4 = 0    # unused'//newline// &
  'Co2Cal.QQExt5 = 0    # unused'//newline// &
  '#'//newline// &
  ''
!----------------------------------------------------------------------
end module ec_default
