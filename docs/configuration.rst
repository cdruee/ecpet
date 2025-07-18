Configuration
=============

Configuration File
------------------

EC-PeT uses a single configuration file. The tokens are mostly identical
to the ones used by EC-frame and modified EC-PACK. The tokens are
organized in groups (corresponding to the different configuration files
used by EC-PACK). The tokens in each group begin with a specific prefix,
followed by a period and the actual token name.

**Comments**: In each line, any characters behind a hash (``#``)
are ignored as comments
(the sequence ``//$`` used by EC-PACK is not supported).

Main Group
~~~~~~~~~~

Files and Directories
^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Token
     - Meaning
   * - OutDir
     - Directory for output files (flux files, intermediate result file,
       flags files), **will be overridden by command line arguments**
   * - DatDir
     - Directory for data files
   * - Parmdir
     - Directory for parameter file (processing parameters,
       calibration files, interval files)
   * - InterName
     - Name of interval file
   * - FluxName
     - Name of ECPACK flux output file

Variable Names
^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Token
     - Meaning
   * - U_var
     - Name of u-velocity variable in TOA5 column definition,
       will be used also for the NetCDF file
   * - V_var
     - Name of v-velocity variable in TOA5 column definition,
       will be used also for the NetCDF file
   * - W_var
     - Name of w-velocity variable in TOA5 column definition,
       will be used also for the NetCDF file
   * - CO2_var
     - Name of CO₂ variables in TOA5 column definition,
       will be used also for the NetCDF file
       (CO₂  concentration should be in kg/m³ or the calibration
       file should take care of that)
   * - Humidity_var
     - Name of humidity variable in TOA5 column definition,
       will be used also for the NetCDF file
       (H₂O concentration should be in kg/m³ or the calibration
       file should take care of that)
   * - Tsonic_var
     - Name of sonic temperature variable in TOA5 column definition,
       will be used also for the NetCDF file
   * - diag_var
     - Name of diagnostic variable TOA5 column definition,
       will be used also for the NetCDF file
   * - Doy_var
     - Name of day of year variable in NetCDF file
   * - Hourmin_var
     - Name of hour/minute variable in NetCDF file
       (presently this should be a la the Campbell
       hour/minutes: e.g. 1845 means 18:45)
   * - sec_var
     - Name of seconds variable in NetCDF

Device Calibration Groups
~~~~~~~~~~~~~~~~~~~~~~~~~

Supported Devices
^^^^^^^^^^^^^^^^^
EC-PeT supports up to four different devices taking measurements at
high frequency (referenced as 'fast data'):

* a three-dimensional sonic anemometer,
* a separate fast thermometer,
* a fast Hygrometer, and
* a fast CO₂ sensor,

as well as up tho three conventional sensors that can be used to
provide potentially more stable reference values for mean values
(referenced as 'slow data'):

* a thermometer,
* a barometer, and
* a hygrometer.

Each sesnsor is optional, except for the anemometer.
If mulitple of these measurements are taken by the same device
(for exapmle: humidity and CO₂), they are configured as if the were
taken by indiviual devices.

Information about the four fast sensors is provided in separate groups:

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Prefix
     - Device
   * - SonCal
     - Sonic anemometer
   * - TcoupCal
     - Fast thermometer (also referred to as thermocouple)
   * - HygCal
     - Fast hygrometer
   * - Co2Cal
     - CO₂ sensor

Device Type Codes
^^^^^^^^^^^^^^^^^

A total of 12 types of sensors is known:

.. list-table::
   :header-rows: 1
   :widths: 10 80

   * - Code
     - Device
   * - 1
     - Campbell Sonic (30 degree angle with vertical)
   * - 2
     - Thermo couple (undefined type)
   * - 3
     - Krypton hygrometer
   * - 4
     - PT100 thermometer
   * - 5
     - Psychrometer (used for what?)
   * - 6
     - :ref:`Wind tunnel calibrated sonic <wind_tunnel_sonic>` anemometer
   * - 7
     - Mierij Lyman-alpha
   * - 8
     - LiCor7500 IR H₂O/CO₂ sensor
   * - 9
     - Kaijo Denki TR90 3-D sonic
   * - 10
     - Kaijo Denki TR61 3-D sonic
   * - 11
     - Gill Solent anemometer (45 degree angle with vertical,
       wind direction might still be incorrect: not tested)
   * - 12
     - :ref:`Generic sonic <generic_sonic>`
       (specific parameters are passed as extra calibration coefficients)

Calibration Parameters
^^^^^^^^^^^^^^^^^^^^^^

Each device group supports the following parameters:

.. list-table::
   :header-rows: 1
   :widths: 25 65

   * - Parameter
     - Description
   * - QQX, QQY, QQZ
     - Position coordinates (m) and height above ground
       (or better: above the displacement height) for
       frequency response corrections
   * - QQType
     - Device type code (see table above)
   * - QQGain
     - Calibration gain factor
   * - QQOffset
     - Calibration offset
   * - QQFunc
     - Calibration function type (1=polynomial, 2=logarithmic polynomial),
       only evaluated with ``QQType`` = 2 (thermocouple),
       3 and 7 (hygrometer), and 8 (H₂O/CO₂ sensor)
   * - QQC0, QQC1, QQOrder
     - Calibration curve coefficients
   * - QQExt1-QQExt5
     - Calibration factors specific to a type of sensor
   * - QQExt5-QQExt9
     - Additional calibration factors specific to
       :ref:`sensor type 12 <generic_sonic>`
   * - QQExt6-QQExt11
     - Additional calibration factors specific to
       :ref:`sensor type 6 <wind_tunnel_sonic>`

Calibration Order
^^^^^^^^^^^^^^^^^

The order in which the various gains,
offsets and calibrations are applied to the data is:

1. If ``QQGain`` present: sample = sample / QQGain
2. If ``QQOffset`` present: sample = sample + QQOffset
3. If ``QQOrder`` present: sample = calibration_function(sample)


Time Selection
~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Token
     - Meaning
   * - DateBegin
     - Beginning time of the period to process, format:
       ``yyyy/mm/dd-hh:mm:ss.ss``,
       **will be overridden by command line arguments**
   * - DateEnd
     - End time of the period to process, format:
       ``yyyy/mm/dd-hh:mm:ss.ss``,
       **will be overridden by command line arguments**
   * - AvgInterval
     - Averaging interval in seconds,
       **will be overridden by command line arguments**

Site-specific Information
~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Token
     - Meaning
   * - ExcludeSector
     - Definition of one or more excluded sectors
       (for example, where the sensors are downwind from a tower).
       This directive has to be repeated for each sector.
       Start and end of each sector should be supplied as
       space-separated list in degrees from north (0-360).
       Sectors including north have to be split at 0°.
   * - Displacement
     - Aerodynamic displacement height at the instrument site

Selection of Tests and Corrections
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 70

   * - Token
     - Meaning
   * - Despiking
     - Select despiking method:

       - ``spk`` = despiking by :cite:`vim_jaot97` based on standard
         deviation over a moving window,
       - ``chr`` = despiking based on value-to-value change rate,
       - ``mad`` = despiking based on median absolute deviation (MAD),
       - (empty) = do not apply despiking
   * - QCdisable
     - Space-separated list of quality control tests to disable for
       faster processing, use three-letter codes from tables
       :ref:`pre_tests` and :ref:`post_tests`.
   * - Qflags
     - Select special ways to treat diagnostic words: ``noirga`` = simulate missing IRGA diag word, ``Campbell`` = rebuild CSAT diagnostic flag if scrambled by Campbell-supplied example program
   * - FlagRules
     - Code for the flux the rule is valid for,
       followed by space-separated list of rules describing how results
       of individual tests should be combined to final output flag.
       See :ref:`flag_rules` for syntax.
   * - InterRules
     - Space-separated list of rules describing interdependence of
       final flags associated with different flux values.
       See :ref:`inter_rules` for syntax.

Fast-data Input File Format
~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 25 65

   * - Token
     - Meaning
   * - FastFmt.U_col
     - Wind along device x axis in m/s
   * - FastFmt.V_col
     - Wind along device y axis in m/s
   * - FastFmt.W_col
     - Wind along device z axis in m/s
   * - FastFmt.Humidity_col
     - Water vapor density in g/m³
   * - FastFmt.TSonic_col
     - Sonic temperature in °C
   * - FastFmt.Press_col
     - Air pressure in kPa
   * - FastFmt.diag_col
     - CSAT3 diagnostic word
   * - FastFmt.agc_col
     - LiCor diagnostic word

Slow-data Input File Format
~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 25 65

   * - Token
     - Meaning
   * - SlowFmt.TRef_col
     - Air temperature in °C
   * - SlowFmt.RelHum_col
     - Relative humidity in percent
   * - SlowFmt.PRef_col
     - Air pressure in hPa

Quality Control Configuration
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

.. note::
   All tokens in this section must be prefixed with the
   string ``QCConf.`` .

Preprocessor tests
^^^^^^^^^^^^^^^^^^

**Instrument flags**

Error flags raised by the instruments usually void usability of the data.
Values not meeting these criteria are treated as missing.

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - csatmask
     - 61440
     - Hi bits must be **lo** in CSAT diagnostic word
   * - irgamask
     - 240
     - Hi bits must be **hi** in LiCor diagnostic word
   * - agclimit
     - 60.
     - Max. accepted value for LiCor auto gain control

**NaN values**

Value representing nans in despiked intermediate output:

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - doutnan
     - NaN
     - produces “Nan” in TOA5 and missing value in NetCDF.
       Other values may be selected if needed.
   * - spfill
     - 0
     - If :math:`= 0`: spikes are repplacd by “Nan”,
       if :math:`\neq 0`: spikes are interpolated


**1. spikes (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - L1
     - 300.
     - Averaging subrecord width in s
   * - spth
     - 3.5
     - Threshold in standard deviations for first pass
   * - spin
     - 0.2
     - Threshold increment per pass in standard deviations
   * - spco
     - 3
     - Max. number of consecutive values regarded as spike
   * - spcr
     - 0.01
     - Max. acceptable fraction of values removed as spikes

**2. Amplitude Resolution (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - widampres
     - 1000
     - Averaging subrecord width in data points
   * - mxem
     - 0.5
     - Max. acceptable fraction of empty cells in histogram

**3. Dropouts (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - widdropout
     - 1000
     - Averaging subrecord width in data points
   * - maxcon1
     - 0.10
     - Max. acceptable fraction of consecutive values per subrecord within 10%-90% of value range
   * - maxcon2
     - 0.06
     - Max. acceptable fraction of consecutive values per subrecord outside 10%-90% of value range

**4. Absolute Limits**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - limu
     - 30.
     - Mean wind limit in m/s
   * - limw
     - 5.
     - Vertical wind limit in m/s
   * - limtl
     - -30.
     - Lower temperature limit in °C
   * - limth
     - 50.
     - Upper temperature limit in °C
   * - limql
     - 0.
     - Lower specific humidity limit in g/kg
   * - limqh
     - 30.
     - Upper specific humidity limit in g/kg
   * - limcl
     - 0.
     - Lower CO₂ concentration in ppm
   * - limch
     - 2500.
     - Upper CO₂ concentration in ppm

**5. Higher Moments (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - maxskew_1
     - 1
     - Skewness threshold for soft flag
   * - maxskew_2
     - 2
     - Skewness threshold for hard flag
   * - minkurt_1
     - 2
     - Lower kurtosis threshold for soft flag
   * - maxkurt_1
     - 5
     - Upper kurtosis threshold for soft flag
   * - minkurt_2
     - 1
     - Lower kurtosis threshold for hard flag
   * - maxkurt_2
     - 8
     - Upper kurtosis threshold for hard flag

**6. discontinuities (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - L1
     - 300.
     - Averaging subrecord width in s

**7. Nonstationarity (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - minred
     - 0.9
     - Min. acceptable reduction of mean wind vector amount compared to mean wind speed
   * - maxrn
     - 0.5
     - Max. acceptable mean, cross, and vector wind relative nonstationarity

**8. Lag correlation (Vickers & Mahrt)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - L2
     - 2.
     - Lag search window in s

**9. Change Rate Spikes**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - chr_u
     - 5.
     - Max. horizontal wind change in m/s
   * - chr_w
     - 5.
     - Max. vertical wind change in m/s
   * - chr_t
     - 5.
     - Max. temperature change in K
   * - chrh2o
     - 3.6
     - Max. specific humidity change in g/m³
   * - chrco2
     - 20.
     - Max. CO₂ concentration change in mg/m³
   * - chrcr
     - 0.01
     - Max. acceptable fraction of values removed as spikes

**10. MAD Spikes**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - madth
     - 5.18
     - Threshold for spike detection in median absolute deviations (MAD). Note: for normal distribution 1.48 MAD correspond to 1 stdev.
   * - madcr
     - 0.01
     - Max. acceptable fraction of values removed as spikes

**11. Stationarity after Foken & Wichura**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - fwsub
     - 6
     - Number of subrecords
   * - fwlimit
     - 0.30
     - Max. acceptable relative difference between subrecord and full record variances

**12. Stationarity  from flux by linear trend**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - cotlimit
     - 0.30
     - Max. acceptable relative difference between covariances
       with and without detrending

**13. Higher moments compared to beta distribution**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - bettol
     - 1.
     - Max. tolerated deviation from borderline beta / gamma distribution
   * - betdet
     - 1.
     - Apply detrending, 0 = no , 1 = yes

**14. Stationarity of variance**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - L1
     - 300.
     - averaging subrecord width in s
   * - betdet
     - 3.
     - Max. variance change between left and right side of a subrecord


**15. Fraction of Turbulence**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - Lf
     - 75
     - Subwindow length in seconds
   * - ftmin1
     - 0.7
     - Min. acceptable fraction before raising a soft flag
   * - ftmin2
     - 0.5
     - Min. acceptable fraction before raising a hard flag

**16. Surviving values**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - msurv1
     - 0.99
     - Minimum acceptable fraction of surviving values before
       raising a soft flag (1)
   * - msurv2
     - 0.90
     - Minimum acceptable fraction of surviving values before
       raising a hard flag (2)

Postprocessor tests
^^^^^^^^^^^^^^^^^^^

**i. Mean vertical wind**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - wlimit
     - 5.
     - Max. acceptable magnitude of mean vertical wind

**ii.  Integrated turb. characteristics (Foken & Wichura)**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - wlimit
     - 0.3
     - Max. acceptable relative difference between measured and
       modeled integr. turb. characteristics (ITC)

**iii. Excluded sector wind direction**

no configurable parameters
(sectors are defined in main configuration file).

**iv. Footprint model after Kormann & Meixner**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - wlimit
     - 0.75
     - Min. acceptable fraction of footprint in the area of interest

**iv. Excessive Error**

.. list-table::
   :header-rows: 1
   :widths: 15 10 65

   * - Parameter
     - Default
     - Meaning
   * - Herrmin
     - 15.
     - Max. acceptable absolute error in sensible heat flux in W/m²
   * - Herrfac
     - 0.3
     - Max. acceptable relative error in sensible heat flux
   * - Eerrmin
     - 15.
     - Max. acceptable absolute error in latent heat flux in W/m²
   * - Eerrfac
     - 0.3
     - Max. acceptable relative error in latent heat flux
   * - Cerrmin
     - 6.5E-8
     - Max. acceptable absolute error in CO₂ flux in kg/m²/s
   * - Cerrfac
     - 0.3
     - Max. acceptable relative error in CO₂ flux
   * - terrmin
     - 0.05
     - Max. acceptable absolute error in momentum flux in N/m²
   * - terrfac
     - 0.12
     - Max. acceptable relative error in momentum flux

Flagging Rules
~~~~~~~~~~~~~~

.. _flag_rules:

Flag Rules Syntax
^^^^^^^^^^^^^^^^^^

Each rule is of the form ``vvv_ttt[al]``:

- ``vvv_ttt`` denotes one individual test result flag of test ``ttt`` applied to input variable ``vvv``
- Available actions are:

  - ``u`` (use): take the maximum value of "used" flags
  - ``i`` (increase): increase, take the maximum value of "used" flags
    and increase by one (0→1, 1→2, 2→2)
  - ``s`` (soft): set flag to 1 (suspicious), if no other condition
    implies a higher value
  - ``h`` (hard): set flag to 2 (bad), if no other condition implies
    a higher value

- If no action is specified, action ``u`` is assumed as default
- ``l`` denotes the minimum value of the flag ``vvv_ttt`` that
  triggers action ``a``

.. _inter_rules:

Inter Rules Syntax
^^^^^^^^^^^^^^^^^^^

Each rule is of the form ``fffaccc[ccc[ccc]]``:

- ``fff`` denotes the target flux, of which the flag should be changed
- ``a`` is the action to be taken:

  - ``i`` (increase): raise the flag of ``fff`` by 1 (0→1, 1→2, 2→2)
  - ``d`` (delete): set the flag of ``fff`` to 2 (bad)

- ``ccc`` denote(s) the condition fluxes
- Action ``a`` is executed if all condition fluxes are 2 (bad)

Area-of-interest File
~~~~~~~~~~~~~~~~~~~~~

The area is given as a polygon. It is assumed that the polygonal
path is a loop, or there is an arc from the last to the first position.
The positions are to be given in meters, relative to the position of
the measurements.

**Comments**: Lines starting with a hash sign (``#``) or any characters
following a hash sign are ignored as comments.

**Example**::

    -999999.  -999999.
     999999.  -999999.
     999999.   999999.
    -999999.   999999.

Configuration Examples
----------------------

Basic Configuration
~~~~~~~~~~~~~~~~~~~

Here's a minimal configuration file example::

    # Basic EC-PeT Configuration
    # Data directories
    DatDir = /data/raw/
    OutDir = /data/processed/
    Parmdir = /data/config/
    
    # Variable names in TOA5 files
    U_var = u
    V_var = v
    W_var = w
    Tsonic_var = Ts
    
    # Time period
    DateBegin = 2023/06/01-00:00:00
    DateEnd = 2023/06/30-23:59:59
    AvgInterval = 1800
    
    # Basic sonic configuration
    SonCal.QQType = 1
    SonCal.QQZ = 3.0
    SonCal.QQGain = 1.0
    SonCal.QQOffset = 0.0

Advanced Configuration
~~~~~~~~~~~~~~~~~~~~~~

For a complete setup with gas analyzer::

    # Advanced EC-PeT Configuration
    # Data and output directories
    DatDir = /data/tower1/raw/
    OutDir = /data/tower1/processed/
    Parmdir = /data/tower1/config/
    
    # File names
    RawFastData = tower1_fast.dat
    RawSlowData = tower1_slow.dat
    FluxName = tower1_fluxes.dat
    
    # Variable mappings
    U_var = Ux
    V_var = Uy  
    W_var = Uz
    Tsonic_var = Ts
    CO2_var = CO2
    Humidity_var = H2O
    diag_var = CSAT_DIAG
    agc_var = IRGA_AGC
    
    # Processing period
    DateBegin = 2023/01/01-00:00:00
    DateEnd = 2023/12/31-23:59:59
    AvgInterval = 1800
    
    # Site information
    Displacement = 0.8
    ExcludeSector = 170 190
    ExcludeSector = 200 220
    
    # Sonic anemometer (CSAT3)
    SonCal.QQType = 1
    SonCal.QQX = 0.0
    SonCal.QQY = 0.0
    SonCal.QQZ = 3.0
    SonCal.QQYaw = 0.0
    SonCal.QQGain = 1.0
    SonCal.QQOffset = 0.0
    
    # Gas analyzer (LI-7500)
    Co2Cal.QQType = 8
    Co2Cal.QQX = 0.15
    Co2Cal.QQY = 0.0
    Co2Cal.QQZ = 3.0
    Co2Cal.QQGain = 1.0
    Co2Cal.QQOffset = 0.0
    
    HygCal.QQType = 8
    HygCal.QQX = 0.15
    HygCal.QQY = 0.0
    HygCal.QQZ = 3.0
    HygCal.QQGain = 1.0
    HygCal.QQOffset = 0.0
    
    # Quality control settings
    Despiking = mad
    QCdisable = 
    
    # Custom QC parameters
    QCConf.madth = 4.0
    QCConf.ftmin1 = 0.8
    QCConf.ftmin2 = 0.6
    QCConf.minfoot = 0.8
    
    # Flag rules for momentum flux
    FlagRules = tau ux__spks uy__spks uz__spkh
    
    # Inter-dependencies
    InterRules = h_0itau e_0itau

