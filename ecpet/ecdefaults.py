########################################
#
# ec-frame default configuration
#
########################################
import numpy as np

#
defaults = {
    'ConfName': {
        'type': 'str',
        'value': "current.conf",
        'comment': "configuration file name"},
    #
    # input data file names
    'RawDir': {
        'type': 'str',
        'value': "in",
        'comment': "directory where to find data files"},
    'RawFormat': {
        'type': 'str',
        'value': "toa5"},
    'RawFastData': {
        'type': 'str',
        'value': "*ts*",
        'comment': "space-separated list of files in RAwDir (or glob patterns)"},
    'RawSlowData': {
        'type': 'str',
        'value': "*rpv*",
        'comment': "space-separated list of files in RAwDir (or glob patterns)"},
    #
    # averaging intervals
    'AvgInterval': {
        'type': 'int',
        'value': "1800",
        'comment': "averaging interval in s"},
    'PlfitInterval': {
        'type': 'int',
        'value': "7",
        'comment': "planar-fit interval in days"},
    #
    # time period to process (empty string = automatic)
    'DateBegin': {
        'type': 'str',
        'value': "",
        'comment': "YYYY/MM/DD hh:mm:ss"},
    'DateEnd': {
        'type': 'str',
        'value': "",
        'comment': "YYYY/MM/DD hh:mm:ss"},
    #
    # output files
    'OutDir': {
        'type': 'str',
        'value': "out",
        'comment': "directory where the output will be written"},
    'FluxName': {
        'type': 'str',
        'value': "ec-flux.dat",
        'comment': "calculated flux data output file"},
    'QCOutName': {
        'type': 'str',
        'value': "qc-flux.dat",
        'comment': "quality-controlled flux data output file"},
    #
    # ---------------------------------------
    #  format of input files
    #  (order of columns)
    # ---------------------------------------
    #
    'fastfmt.U_col': {
        'type': 'int',
        'value': "3",
        'comment': "u column number in input files"},
    'fastfmt.V_col': {
        'type': 'int',
        'value': "4",
        'comment': "v column number in input files"},
    'fastfmt.W_col': {
        'type': 'int',
        'value': "5",
        'comment': "w column number in input files"},
    'fastfmt.Tsonic_col': {
        'type': 'int',
        'value': "8",
        'comment': "Ts column number in input files"},
    'fastfmt.Tcouple_col': {
        'type': 'int',
        'value': "0",
        'comment': "Tcoup column number in input files"},
    'fastfmt.Humidity_col': {
        'type': 'int',
        'value': "7",
        'comment': "q column number in input files"},
    'fastfmt.CO2_col': {
        'type': 'int',
        'value': "6",
        'comment': "co2 column number in input files"},
    'fastfmt.Press_col': {
        'type': 'int',
        'value': "9",
        'comment': "pres column number in input files"},
    'fastfmt.diag_col': {
        'type': 'int',
        'value': "10",
        'comment': "diag_cast column number in input files"},
    'fastfmt.agc_col': {
        'type': 'int',
        'value': "11",
        'comment': "diag_irga column number in input files"},
    #
    'fastfmt.U_nam': {
        'type': 'str',
        'value': "",
        'comment': "u column name in input files"},
    'fastfmt.V_nam': {
        'type': 'str',
        'value': "",
        'comment': "v column name in input files"},
    'fastfmt.W_nam': {
        'type': 'str',
        'value': "",
        'comment': "w column name in input files"},
    'fastfmt.Tsonic_nam': {
        'type': 'str',
        'value': "",
        'comment': "ts column name in input files"},
    'fastfmt.Tcouple_nam': {
        'type': 'str',
        'value': "",
        'comment': "tcoup column name in input files"},
    'fastfmt.Humidity_nam': {
        'type': 'str',
        'value': "",
        'comment': "q column name in input files"},
    'fastfmt.CO2_nam': {
        'type': 'str',
        'value': "",
        'comment': "co2 column name in input files"},
    'fastfmt.Press_nam': {
        'type': 'str',
        'value': "",
        'comment': "pres column name in input files"},
    'fastfmt.diag_nam': {
        'type': 'str',
        'value': "",
        'comment': "diag_csat column name in input files"},
    'fastfmt.agc_nam': {
        'type': 'str',
        'value': "",
        'comment': "diag_irga column name in input files"},
    #
    'slowfmt.Tref_col': {
        'type': 'int',
        'value': "3",
        'comment': "tref column number in input files"},
    'slowfmt.RelHum_col': {
        'type': 'int',
        'value': "4",
        'comment': "relhum column number in input files"},
    'slowfmt.Pref_col': {
        'type': 'int',
        'value': "6",
        'comment': "p reference column number in input files"},
    #
    'slowfmt.Tref_nam': {
        'type': 'str',
        'value': "",
        'comment': "tref column name in input files"},
    'slowfmt.RelHum_nam': {
        'type': 'str',
        'value': "",
        'comment': "relhum column name in input files"},
    'slowfmt.Pref_nam': {
        'type': 'str',
        'value': "",
        'comment': "p reference column name in input files"},
    #
    # ---------------------------------------
    #  internal settings
    # ---------------------------------------
    #
    'nproc': {
        'type': 'int',
        'value': "0",
        'comment': "parallel processes (0=auto)"},
    #
    # directories
    'ExeDir': {
        'type': 'str',
        'value': "",
        'comment': "executables directory"},
    'DatDir': {
        'type': 'str',
        'value': "work",
        'comment': "intermediated data directory"},
    'Parmdir': {
        'type': 'str',
        'value': ".",
        'comment': "parameter file directory"},
    #
    # file names
    'ec_pre': {
        'type': 'str',
        'value': "ec_pre",
        'comment': "default file name"},
    'ec_fit': {
        'type': 'str',
        'value': "planang",
        'comment': "default file name"},
    'ec_calc': {
        'type': 'str',
        'value': "ec_ncdf",
        'comment': "default file name"},
    'ec_post': {
        'type': 'str',
        'value': "ec_post",
        'comment': "default file name"},
    'PlfIntName': {
        'type': 'str',
        'value': "inter-plfit.dat",
        'comment': "default file name"},
    'InterName': {
        'type': 'str',
        'value': "inter-ec.dat",
        'comment': "default file name"},
    'PlfName': {
        'type': 'str',
        'value': "planang.dat",
        'comment': "default file name"},
    #
    # netcdf variable names
    'U_var': {
        'type': 'str',
        'value': "Ux",
        'comment': "intermediate file variable name"},
    'V_var': {
        'type': 'str',
        'value': "Uy",
        'comment': "intermediate file variable name"},
    'W_var': {
        'type': 'str',
        'value': "Uz",
        'comment': "intermediate file variable name"},
    'Tsonic_var': {
        'type': 'str',
        'value': "Ts",
        'comment': "intermediate file variable name"},
    'Tcouple_var': {
        'type': 'str',
        'value': "Tcoup",
        'comment': "intermediate file variable name"},
    'Humidity_var': {
        'type': 'str',
        'value': "h2o",
        'comment': "intermediate file variable name"},
    'CO2_var': {
        'type': 'str',
        'value': "co2",
        'comment': "intermediate file variable name"},
    'Press_var': {
        'type': 'str',
        'value': "Press",
        'comment': "intermediate file variable name"},
    'Hourmin_var': {
        'type': 'str',
        'value': "hour_min",
        'comment': "intermediate file variable name"},
    'Doy_var': {
        'type': 'str',
        'value': "doy",
        'comment': "intermediate file variable name"},
    'sec_var': {
        'type': 'str',
        'value': "sec",
        'comment': "intermediate file variable name"},
    'year_var': {
        'type': 'str',
        'value': "year",
        'comment': "intermediate file variable name"},
    'diag_var': {
        'type': 'str',
        'value': "diag_csat",
        'comment': "intermediate file variable name"},
    'agc_var': {
        'type': 'str',
        'value': "diag_irga",
        'comment': "intermediate file variable name"},
    #
    #
    'QCdisable': {
        'type': 'str',
        'value': "fkm",
        'comment': "qc tests to skip possible values: spk res drp lim mom dis nst lag chr mad fws cot bet vst ftu srv cmx & mnw itc exs fkm exe"},
    'PreOutFormat': {
        'type': 'str',
        'value': "",
        'comment': "intermediate file format: possible values: NetCDF TOA5"},
    'Despiking': {'type': 'str',
                  'value': "mad",
                  'comment': "selected despiking method: possible values: spk mad chr"},
    'Qflags': {
        'type': 'str',
        'value': "",
        'comment': "special flags: possible values: Campbell noirga"},
    'InstLatLon': {
        'type': 'str',
        'value': "",
        'comment': "Instrument position Latt,Lon"},
    'SourceArea': {
        'type': 'str',
        'value': "",
        'comment': "source area file name"},
    'Displacement': {
        'type': 'float',
        'value': np.nan,
        'comment': "displacement height in m"},
    'ExcludeSector': {
        'type': 'str',
        'value': "",
        'comment': "excluded sectors"},
    #
    # ---------------------------------------
    # preprocessor setting
    # ---------------------------------------
    #
    # slow reference consitency limits
    'qcconf.limrrfl': {
        'type': 'float',
        'value': '0.'},
    'qcconf.limrrfh': {
        'type': 'float',
        'value': '100.'},
    'qcconf.limrtcl': {
        'type': 'float',
        'value': '-30.'},
    'qcconf.limrtch': {
        'type': 'float',
        'value': '50.'},
    'qcconf.limrppl': {
        'type': 'float',
        'value': '750.'},
    'qcconf.limrpph': {
        'type': 'float',
        'value': '1100.'},
    # instrument flags
    'qcconf.csatmask': {
        'type': 'int',
        'value': "61440",
        'comment': "bits that must me lo"},
    'qcconf.irgamask': {
        'type': 'int',
        'value': "240",
        'comment': "bits that must be hi"},
    'qcconf.agclimit': {
        'type': 'float',
        'value': "70.",
        'comment': "max acceptable auto-gain control value"},
    # 1 spikes  (using window width L1)
    'qcconf.L1': {
        'type': 'float',
        'value': "300.",
        'comment': "in s"},
    'qcconf.spth': {
        'type': 'float',
        'value': "3.5",
        'comment': "threshold in stdev"},
    'qcconf.spin': {
        'type': 'float',
        'value': "0.2",
        'comment': "threshold increase in stdev per pass"},
    'qcconf.spco': {
        'type': 'int',
        'value': "3",
        'comment': "max consecutive values regarded as spike"},
    'qcconf.spcr': {
        'type': 'float',
        'value': "0.01",
        'comment': "acceptable fraction of spikes per interval"},
    # 2 amplitude resolution
    'qcconf.widampres': {
        'type': 'int',
        'value': "1000",
        'comment': "window with"},
    'qcconf.mxem': {
        'type': 'float',
        'value': "0.5",
        'comment': "acceptable fraction of empty bins in each window"},
    # 3 dropouts
    'qcconf.widdropout': {
        'type': 'int',
        'value': "1000",
        'comment': "window with"},
    'qcconf.maxcon1': {
        'type': 'float',
        'value': "0.10",
        'comment': "acceptable fraction of consec. values in one bin (10-90%)"},
    'qcconf.maxcon2': {
        'type': 'float',
        'value': "0.06",
        'comment': "acceptable fraction of consec. values in one bin (<10,>90%)"},
    # 4 absolute limits
    'qcconf.limu': {
        'type': 'float',
        'value': "50.",
        'comment': "horizontal wind speed in m/s"},
    'qcconf.limw': {
        'type': 'float',
        'value': "5.",
        'comment': "vertical wind speed in m/s"},
    'qcconf.limtl': {
        'type': 'float',
        'value': "-30.",
        'comment': "minimum temperature in C"},
    'qcconf.limth': {
        'type': 'float',
        'value': "50.",
        'comment': "maximum temperature in C"},
    'qcconf.limql': {
        'type': 'float',
        'value': "0.",
        'comment': "minimum specific humidity in g/kg"},
    'qcconf.limqh': {
        'type': 'float',
        'value': "30.",
        'comment': "maximum specific humidity in g/kg"},
    'qcconf.limcl': {
        'type': 'float',
        'value': "30.",
        'comment': "minimum CO2 mixing ratio in umol/mol"},
    'qcconf.limch': {
        'type': 'float',
        'value': "1000.",
        'comment': "maximum CO2 mixing ratio in umol/mol"},
    # 5 higher moments
    'qcconf.maxskew_1': {
        'type': 'float',
        'value': "1.",
        'comment': "skewness treshold for soft flag"},
    'qcconf.maxskew_2': {
        'type': 'float',
        'value': "2.",
        'comment': "skewness treshold for hard flag"},
    'qcconf.minkurt_1': {
        'type': 'float',
        'value': "2.",
        'comment': "min kurtosis treshold for soft flag"},
    'qcconf.maxkurt_1': {
        'type': 'float',
        'value': "5.",
        'comment': "max kurtosis treshold for soft flag"},
    'qcconf.minkurt_2': {
        'type': 'float',
        'value': "1.",
        'comment': "min kurtosis treshold for hard flag"},
    'qcconf.maxkurt_2': {
        'type': 'float',
        'value': "8.",
        'comment': "hard kurtosis treshold for hard flag"},
    # 7 nonstationarity
    'qcconf.minred': {
        'type': 'float',
        'value': "0.9",
        'comment': "min acceptable wind speed reduction (in 1)"},
    'qcconf.maxrn': {
        'type': 'float',
        'value': "0.5",
        'comment': "max acceptable wind speed change (in 1)"},
    # 8 lag correlation
    'qcconf.L2': {
        'type': 'float',
        'value': "2.",
        'comment': "in s"},
    # 9 change rate spikes
    'qcconf.chr_u': {
        'type': 'float',
        'value': "5.",
        'comment': "max point-to-point change in horiz. wind (m/s)"},
    'qcconf.chr_w': {
        'type': 'float',
        'value': "5.",
        'comment': "max point-to-point change in verti. wind (m/s)"},
    'qcconf.chr_t': {
        'type': 'float',
        'value': "5.",
        'comment': "max point-to-point change in Temperature (K)"},
    'qcconf.chrh2o': {
        'type': 'float',
        'value': "3.6",
        'comment': "max point-to-point change in h20 density (g/m^3)  (3.6 = 0.714 kg/m^3 *  5.E-3 mol/mol)"},
    'qcconf.chrco2': {
        'type': 'float',
        'value': "20.",
        'comment': "max point-to-point change in co2 density (mg/m^3) (20. = 1.960 kg/m^3 * 10.E-6 mol/lol)"},
    'qcconf.chrcr': {
        'type': 'float',
        'value': "0.01",
        'comment': "acceptable fraction of spikes per interval"},
    # 10 mad spikes
    'qcconf.mader': {
        'type': 'int',
        'value': "0",
        'comment': "0th derivative = use data values"},
    'qcconf.madth': {
        'type': 'float',
        'value': "6.5",
        'comment': "max median absolute deviation (mad 1.48 equals 1 sigma 5.18= 1.48*3.5)"},
    'qcconf.madcr': {
        'type': 'float',
        'value': "0.01",
        'comment': "acceptable fraction of spikes per interval"},
    # 11 stationariry after Foken & Wichura
    'qcconf.fwsub': {
        'type': 'int',
        'value': "6",
        'comment': "number of subrecords"},
    'qcconf.fwlim1': {
        'type': 'float',
        'value': "0.30",
        'comment': "max acceptable difference average-mean covariance (in 1)"},
    'qcconf.fwlim2': {
        'type': 'float',
        'value': "0.75",
        'comment': "max acceptable difference average-mean covariance (in 1)"},
    # 12 stationarity from flux by linear trend
    'qcconf.cotlimit': {
        'type': 'float',
        'value': "0.30",
        'comment': "max relative difference detrended minus block-mean covariance (in 1)"},
    # 13 Higher moments compared to beta distribution
    'qcconf.bettol': {
        'type': 'float',
        'value': "1.",
        'comment': "tolerance above which distrib is too leptocurtic"},
    'qcconf.betdet': {
        'type': 'float',
        'value': "1.",
        'comment': "detrend (<>0) data before calculating moments"},
    # 14 Stationarity of variance
    'qcconf.vstlim': {
        'type': 'float',
        'value': "3.",
        'comment': "max relative variance change"},
    # 15 Turbulent fraction
    'qcconf.Lf': {
        'type': 'int',
        'value': "75",
        'comment': "subwindow width in s"},
    'qcconf.ftmin1': {
        'type': 'float',
        'value': "0.7",
        'comment': "min turbulent fraction (soft flag)"},
    'qcconf.ftmin2': {
        'type': 'float',
        'value': "0.5",
        'comment': "min turbulent fraction (hard flag)"},
    # 16 Surving values
    'qcconf.msurv1': {
        'type': 'float',
        'value': "0.99",
        'comment': "minimum survivinig data (soft flag)"},
    'qcconf.msurv2': {
        'type': 'float',
        'value': "0.90",
        'comment': "minimum survivinig data (hard flag)"},
    # value representing nans in despiked output
    'qcconf.spfill': {
        'type': 'int',
        'value': "1",
        'comment': "1=interpolate spikes; 0=set spikes nan"},
    'qcconf.outnan': {
        'type': 'float',
        'value': "-9999.",
        'comment': ""},
    #
    # ---------------------------------------
    # turbulence processor settings
    # ---------------------------------------
    #
    #
    'Par.DoIterate': {
        'type': 'bool',
        'value': True},
    'Par.MaxIter': {
        'type': 'int',
        'value': '10'},
    #
    'Par.FREQ': {
        'type': 'float',
        'value': "20.",
        'comment': "! [Hz] Sample frequency datalogger"},
    #
    'Par.PitchLim': {
        'type': 'float',
        'value': "30.",
        'comment': "! [degree] Limit when Mean(W) is turned to zero"},
    'Par.RollLim': {
        'type': 'float',
        'value': "30.",
        'comment': "! [degree] Limit when Cov(V,W) is turned to zero"},
    #
    'Par.PreYaw': {
        'type': 'float',
        'value': "0.",
        'comment': "Fixed pitch angle for known tilt-correction"},
    'Par.PrePitch': {
        'type': 'float',
        'value': "0.",
        'comment': "Fixed yaw angle for known tilt-correction"},
    'Par.PreRoll': {
        'type': 'float',
        'value': "0.",
        'comment': "Fixed roll angle for known tilt-correction"},
    #
    'Par.LLimit': {
        'type': 'float',
        'value': "0.85",
        'comment': "! Smallest acceptable freq-response corr. factor"},
    'Par.ULimit': {
        'type': 'float',
        'value': "1.15",
        'comment': "! Largest acceptable freq-response corr. factor"},
    #
    'Par.DoCrMean': {
        'type': 'bool',
        'value': True,
        'comment': "! Replace mean quantities by better estimates"},
    'Par.DoDetrend': {
        'type': 'bool',
        'value': False,
        'comment': "! Correct data for linear trend"},
    'Par.DoSonic': {
        'type': 'bool',
        'value': True,
        'comment': "! Correct sonic temperature for humidity"},
    'Par.DoTilt': {
        'type': 'bool',
        'value': False,
        'comment': "! Perform true tilt-correction with known angles"},
    'Par.DoYaw': {
        'type': 'bool',
        'value': True,
        'comment': "! Turn system such that Mean(V) --> 0"},
    'Par.DoPitch': {
        'type': 'bool',
        'value': False,
        'comment': "! Turn system such that Mean(W) --> 0"},
    'Par.DoRoll': {
        'type': 'bool',
        'value': False,
        'comment': "! Turn System such that Cov(W,V) --> 0"},
    'Par.DoFreq': {
        'type': 'bool',
        'value': True,
        'comment': "! Correct for poor frequency response"},
    'Par.DoO2': {
        'type': 'bool',
        'value': True,
        'comment': "! Correct hygrometer for oxygen-sensitivity"},
    'Par.DoWebb': {
        'type': 'bool',
        'value': True,
        'comment': "! Calculate mean velocity according to Webb"},
    'Par.DoStruct': {
        'type': 'bool',
        'value': True,
        'comment': "! Calculate structure coefficients"},
    'Par.StructSep': {
        'type': 'float',
        'value': "0.15",
        'comment': "separation (in m) used for calculation of structure parameters"},
    'Par.DoPF': {
        'type': 'bool',
        'value': True,
        'comment': "Do planar fit untilting (produce angles before with planang)"},
    'Par.PFValid': {
        'type': 'float',
        'value': "0.99",
        'comment': "Fraction of valid samples required to include interval in planar fit"},
    #
    'Par.DoErrFiSi': {
        'type': 'bool',
        'value': True,
        'comment': "Calculate alternate error of covariances after Finkelstein&Sims"},
    #
    'Par.DoPrint': {
        'type': 'bool',
        'value': False,
        'comment': "! Skip printing intermediate results or not?"},
    #
    # ---------------------------------------
    # postprocessor settings
    # ---------------------------------------
    #
    # i. mean vertical wind
    'qcconf.wlimit1': {
        'type': 'float',
        'value': '0.1'},
    'qcconf.wlimit2': {
        'type': 'float',
        'value': '0.15'},
    # ii. integr. turb. characteristics after Foken & Wichura
    'qcconf.itclim1': {
        'type': 'float',
        'value': '0.3'},
    'qcconf.itclim2': {
        'type': 'float',
        'value': '1.0'},
    'qcconf.itchmin': {
        'type': 'float',
        'value': '10.'},
    # iii. excluded sector wind direction
    #          set in main configuration if needed
    # iv. footprint model after Kormann & Meixner
    'qcconf.minfoot': {
        'type': 'float',
        'value': '0.70'},
    # iv. exessive error
    'qcconf.Herrmin': {
        'type': 'float',
        'value': '15.'},
    'qcconf.Herrfac': {
        'type': 'float',
        'value': '0.3'},
    'qcconf.Eerrmin': {
        'type': 'float',
        'value': '15.'},
    'qcconf.Eerrfac': {
        'type': 'float',
        'value': '0.3'},
    'qcconf.Cerrmin': {
        'type': 'float',
        'value': '6.5E-8'},
    'qcconf.Cerrfac': {
        'type': 'float',
        'value': '0.3'},
    'qcconf.terrmin': {
        'type': 'float',
        'value': '0.05'},
    'qcconf.terrfac': {
        'type': 'float',
        'value': '0.12'},
    #
    # flux-flag dependecies
    'qcconf.flag_tau': {
        'type': 'str',
        'value': "ux__lim uy__lim uz__lim ux__srvh2 uy__srvh2 uz__srvh2 ux__fws uy__fws uz__mnwi1 uz__mnwh2 ux__exs ux__itc uz__itc"},
    'qcconf.flag_h_0': {
        'type': 'str',
        'value': "ts__lim uz__lim ts__srvh2 uz__srvh2 ts__fws uz__mnwi1 uz__mnwh2 ux__exs uz__itc"},
    'qcconf.flag_e_0': {
        'type': 'str',
        'value': "h2o_lim uz__lim h2o_srvh2 uz__srvh2 h2o_fws uz__mnwi1 uz__mnwh2 ux__exs uz__itc"},
    'qcconf.flag_fc2': {
        'type': 'str',
        'value': "co2_lim uz__lim co2_srvh2 uz__srvh2 co2_fws uz__mnwi1 uz__mnwh2 ux__exs uz__itc"},
    #
    'qcconf.interrule': {
        'type': 'str',
        'value': "h_0ie_0 fc2ie_0"},
    #
    'qcconf.kill': {
        'type': 'int',
        'value': '2'},
    #
    # ---------------------------------------
    # Calibrations
    # ---------------------------------------
    #
    # external calibration files
    # SonName="calib-sonic.conf"
    # Coupname="calib-thermo.conf"
    # HygName="calib-hygro-h2o.conf"
    # CO2Name="calib-hygro-co2.conf"
    #
    #
    'SonCal.QQType': {
        'type': 'int',
        'value': "1",
        'comment': "Either of the ApXXXXXX numbers"},
    'SonCal.QQIdent': {
        'type': 'int',
        'value': "0",
        'comment': "True series-number of the apparatus"},
    'SonCal.QQGain': {
        'type': 'int',
        'value': "1",
        'comment': "Gain in this experiment"},
    'SonCal.QQOffset': {
        'type': 'int',
        'value': "0",
        'comment': "Offset in this experiment"},
    'SonCal.QQX': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute x-position of the focal point"},
    'SonCal.QQY': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute y-position of the focal point"},
    'SonCal.QQZ': {
        'type': 'float',
        'value': "2.0",
        'comment': "[m] Absolute z-position of the focal point"},
    'SonCal.QQC0': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC1': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC2': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC3': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC4': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC5': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQC6': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQYaw': {
        'type': 'int',
        'value': "0",
        'comment': "[degree] Yaw angle of apparatus relative to north"},
    'SonCal.QQPitch': {
        'type': 'int',
        'value': "0",
        'comment': "Pitch angle"},
    'SonCal.QQRoll': {
        'type': 'int',
        'value': "0",
        'comment': "Roll angle"},
    'SonCal.QQOrder': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQFunc': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQPath': {
        'type': 'float',
        'value': "0.1",
        'comment': "[m] Path length over which sensor integrates"},
    'SonCal.QQTime': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'SonCal.QQDelay': {
        'type': 'int',
        'value': "0",
        'comment': "[ms] Delay of this apparatus"},
    'SonCal.QQExt1': {
        'type': 'int',
        'value': "0",
        'comment': "unused ? Factor for conversion of sonic temperature signal"},
    'SonCal.QQExt2': {
        'type': 'int',
        'value': "1",
        'comment': "unused ? Multiplication factor for sonic temperature due to path length"},
    'SonCal.QQExt3': {
        'type': 'float',
        'value': "0.0",
        'comment': "[m] distance w-u"},
    'SonCal.QQExt4': {
        'type': 'float',
        'value': "0.1",
        'comment': "[m] path length sonic T"},
    'SonCal.QQExt5': {
        'type': 'int',
        'value': "0",
        'comment': "Additional calibration coefficient"},
    # SonCal.QQExt6 = 0    # Additional calibration coefficient
    # SonCal.QQExt7 = 0    # Additional calibration coefficient
    # SonCal.QQExt8 = 0    # Additional calibration coefficient
    # SonCal.QQExt9 = 0    # Additional calibration coefficient
    # SonCal.QQExt10 = 0   # Additional calibration coefficient (Only QQType=6)
    # SonCal.QQExt11 = 0   # Additional calibration coefficient (Only QQType=6)
    #
    'CoupCal.QQType': {
        'type': 'int',
        'value': "2",
        'comment': "Either of the ApXXXXXX numbers"},
    'CoupCal.QQIdent': {
        'type': 'int',
        'value': "0",
        'comment': "True series-number of the apparatus"},
    'CoupCal.QQGain': {
        'type': 'int',
        'value': "1",
        'comment': "Gain in this experiment"},
    'CoupCal.QQOffset': {
        'type': 'int',
        'value': "0",
        'comment': "Offset in this experiment"},
    'CoupCal.QQX': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute x-position of the focal point"},
    'CoupCal.QQY': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute y-position of the focal point"},
    'CoupCal.QQZ': {
        'type': 'float',
        'value': "2.0",
        'comment': "[m] Absolute z-position of the focal point"},
    'CoupCal.QQC0': {
        'type': 'int',
        'value': "0",
        'comment': "Zeroth order coefficient of calibration"},
    'CoupCal.QQC1': {
        'type': 'int',
        'value': "1",
        'comment': "First order coefficient of calibration"},
    'CoupCal.QQC2': {
        'type': 'int',
        'value': "0",
        'comment': "Second order coefficient of calibration"},
    'CoupCal.QQC3': {
        'type': 'int',
        'value': "0",
        'comment': "Third order coefficient of calibration"},
    'CoupCal.QQC4': {
        'type': 'int',
        'value': "0",
        'comment': "Fourth order coefficient of calibration"},
    'CoupCal.QQC5': {
        'type': 'int',
        'value': "0",
        'comment': "Fifth order coefficient of calibration"},
    'CoupCal.QQC6': {
        'type': 'int',
        'value': "0",
        'comment': "Sixth order coefficient of calibration"},
    'CoupCal.QQYaw': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQPitch': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQRoll': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQOrder': {
        'type': 'int',
        'value': "1",
        'comment': "Order of the calibration model"},
    'CoupCal.QQFunc': {
        'type': 'int',
        'value': "1",
        'comment': "Type of fitfunction"},
    'CoupCal.QQPath': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQTime': {
        'type': 'int',
        'value': "0",
        'comment': "Time constant"},
    'CoupCal.QQDelay': {
        'type': 'int',
        'value': "0",
        'comment': "[ms] Delay of this apparatus"},
    'CoupCal.QQExt1': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQExt2': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQExt3': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQExt4': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'CoupCal.QQExt5': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    #
    'HygCal.QQType': {
        'type': 'int',
        'value': "8",
        'comment': "Either of the ApXXXXXX numbers"},
    'HygCal.QQIdent': {
        'type': 'int',
        'value': "0",
        'comment': "True series-number of the apparatus"},
    'HygCal.QQGain': {
        'type': 'int',
        'value': "1000",
        'comment': "Gain in this experiment"},
    'HygCal.QQOffset': {
        'type': 'int',
        'value': "0",
        'comment': "Offset in this experiment"},
    'HygCal.QQX': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute x-position of the focal point"},
    'HygCal.QQY': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute y-position of the focal point"},
    'HygCal.QQZ': {
        'type': 'float',
        'value': "2.0",
        'comment': "[m] Absolute z-position of the focal point"},
    'HygCal.QQC0': {
        'type': 'int',
        'value': "0",
        'comment': "Zeroth order coefficient of calibration"},
    'HygCal.QQC1': {
        'type': 'int',
        'value': "1",
        'comment': "First order coefficient of calibration"},
    'HygCal.QQC2': {
        'type': 'int',
        'value': "0",
        'comment': "Second order coefficient of calibration"},
    'HygCal.QQC3': {
        'type': 'int',
        'value': "0",
        'comment': "Third order coefficient of calibration"},
    'HygCal.QQC4': {
        'type': 'int',
        'value': "0",
        'comment': "Fourth order coefficient of calibration"},
    'HygCal.QQC5': {
        'type': 'int',
        'value': "0",
        'comment': "Fifth order coefficient of calibration"},
    'HygCal.QQC6': {
        'type': 'int',
        'value': "0",
        'comment': "Sixth order coefficient of calibration"},
    'HygCal.QQYaw': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQPitch': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQRoll': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQOrder': {
        'type': 'int',
        'value': "1",
        'comment': "Order of the calibration model"},
    'HygCal.QQFunc': {
        'type': 'int',
        'value': "1",
        'comment': "Type of fitfunction"},
    'HygCal.QQPath': {
        'type': 'float',
        'value': "0.1",
        'comment': "[m] Path length over which sensor integrates"},
    'HygCal.QQTime': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQDelay': {
        'type': 'int',
        'value': "0",
        'comment': "[ms] Delay of this apparatus"},
    'HygCal.QQExt1': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQExt2': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQExt3': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQExt4': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'HygCal.QQExt5': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    #
    'Co2Cal.QQType': {
        'type': 'int',
        'value': "8",
        'comment': "Either of the ApXXXXXX numbers"},
    'Co2Cal.QQIdent': {
        'type': 'int',
        'value': "0",
        'comment': "True series-number of the apparatus"},
    'Co2Cal.QQGain': {
        'type': 'int',
        'value': "1000000",
        'comment': "Gain in this experiment"},
    'Co2Cal.QQOffset': {
        'type': 'int',
        'value': "0",
        'comment': "Offset in this experiment"},
    'Co2Cal.QQX': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute x-position of the focal point"},
    'Co2Cal.QQY': {
        'type': 'int',
        'value': "0",
        'comment': "Absolute y-position of the focal point"},
    'Co2Cal.QQZ': {
        'type': 'float',
        'value': "2.0",
        'comment': "[m] Absolute z-position of the focal point"},
    'Co2Cal.QQC0': {
        'type': 'int',
        'value': "0",
        'comment': "Zeroth order coefficient of calibration"},
    'Co2Cal.QQC1': {
        'type': 'int',
        'value': "1",
        'comment': "First order coefficient of calibration"},
    'Co2Cal.QQC2': {
        'type': 'int',
        'value': "0",
        'comment': "Second order coefficient of calibration"},
    'Co2Cal.QQC3': {
        'type': 'int',
        'value': "0",
        'comment': "Third order coefficient of calibration"},
    'Co2Cal.QQC4': {
        'type': 'int',
        'value': "0",
        'comment': "Fourth order coefficient of calibration"},
    'Co2Cal.QQC5': {
        'type': 'int',
        'value': "0",
        'comment': "Fifth order coefficient of calibration"},
    'Co2Cal.QQC6': {
        'type': 'int',
        'value': "0",
        'comment': "Sixth order coefficient of calibration"},
    'Co2Cal.QQYaw': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQPitch': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQRoll': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQOrder': {
        'type': 'int',
        'value': "1",
        'comment': "Order of the calibration model"},
    'Co2Cal.QQFunc': {
        'type': 'int',
        'value': "1",
        'comment': "Type of fitfunction"},
    'Co2Cal.QQPath': {
        'type': 'float',
        'value': "0.1",
        'comment': "[m] Path length over which sensor integrates"},
    'Co2Cal.QQTime': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQDelay': {
        'type': 'int',
        'value': "0",
        'comment': "[ms] Delay of this apparatus"},
    'Co2Cal.QQExt1': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQExt2': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQExt3': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQExt4': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    'Co2Cal.QQExt5': {
        'type': 'int',
        'value': "0",
        'comment': "unused"},
    #
}
