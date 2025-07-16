Output Files
============

EC-PeT generates several types of output files that provide comprehensive information about the processed data, quality control results, and computed fluxes. All output files follow standardized formats for easy integration with other analysis tools.

Preprocessor Test Results
-------------------------

The preprocessor test output results are written into one file. Each line corresponds to one record. Apart from the headers, each line in this file corresponds to the same line in the interval and EC-PACK flux data file.

File Structure
~~~~~~~~~~~~~~

Each line contains:

1. **Time information**: Start and end time of the record in three consecutive integer values: day of year, hour and minute (identical to the interval file)
2. **Quality control flags**: For each test and each variable, grouped by the tests
3. **Quality measures**: Calculated during the tests for each variable, grouped by the individual measures

The first line contains a space-separated list of column titles. Flag titles are constructed as variable-ID, underscore, test-ID.

Variable IDs
~~~~~~~~~~~~

The variable IDs used in output files are:

.. list-table::
   :header-rows: 1
   :widths: 20 60

   * - Variable ID
     - Description
   * - ``ux_``
     - U-component of wind velocity
   * - ``uy_``
     - V-component of wind velocity  
   * - ``uz_``
     - W-component of wind velocity
   * - ``co2``
     - CO₂ concentration
   * - ``h2o``
     - H₂O concentration
   * - ``ts_``
     - Sonic temperature
   * - ``prs``
     - Pressure

Quality Measures
~~~~~~~~~~~~~~~~

The quality measures output include:

.. list-table::
   :header-rows: 1
   :widths: 15 75

   * - Code
     - Description
   * - ``qmnan``
     - Fraction of values removed due to error flags raised by the sensor
   * - ``qmspk``
     - Fraction of values removed as spikes by standard deviation despiking
   * - ``qmebi``
     - Maximum fraction of empty bins of the value distribution
   * - ``qmcon``
     - Maximum number of consecutive values falling into the same bins
   * - ``qmskw``
     - Skewness of the values in the record
   * - ``qmkrt``
     - Kurtosis of the values in the record
   * - ``qmtrs``
     - Maximum Haar transform value in the record
   * - ``qmvrn``
     - Maximum coherent variance change value
   * - ``qmred``
     - Minimum reduction of mean wind vector amount compared to mean wind speed
   * - ``qmrnu``
     - Along-wind relative nonstationarity
   * - ``qmrnv``
     - Cross-wind relative nonstationarity
   * - ``qmrns``
     - Vector wind relative nonstationarity
   * - ``qmlag``
     - Response ratio (correlation at zero shift normalized by maximum correlation)
   * - ``qmcsp``
     - Fraction of values removed as spikes by change rate despiking
   * - ``qmrat``
     - Maximum value-to-value change rate in record
   * - ``qmmsp``
     - Fraction of values removed as spikes by MAD despiking
   * - ``qmfwd``
     - Difference between averaged subrecord covariance and record covariance
   * - ``qmtrd``
     - Difference between covariances with and without linear detrending
   * - ``qmbdv``
     - Kurtosis deviation from Gaussian distribution
   * - ``qmbpp``, ``qmbpq``
     - Parameters p and q of estimated probability density function
   * - ``qmbpi``, ``qmbpx``
     - Minimum and maximum values of variable in record
   * - ``qmvst``
     - Maximum coherent variance change value
   * - ``qmftu``
     - Turbulent fraction
   * - ``qmsrv``
     - Fraction of values not removed as spikes or due to instrument flags

Example Output
~~~~~~~~~~~~~~

::

    doy1 h1 m1 doy2 h2 m2 ux__spk uy__spk uz__spk ... ux__qmspk uy__qmspk ...
    180 12 00 180 12 30  0 0 0 ...  0.1944E-03  0.000      ...
    180 12 30 180 13 00  0 0 0 ...  0.2222E-03  0.5556E-04 ...
    180 13 00 180 13 30  2 2 2 ...         NaN         NaN ...

Postprocessor Test Results  
--------------------------

The format is the same as for the preprocessor test results, except that test results are not grouped by individual variables but by fluxes. Quality measures are only calculated for tests that apply to all fluxes.

File Structure
~~~~~~~~~~~~~~

Each line contains:

1. **Time information**: Start and end time in three integer values (day of year, hour, minute)
2. **Quality control flags**: For each test and each flux, grouped by tests
3. **Quality measures**: Calculated during the tests

.. note::
   Except for the excessive error test, flags are identical for all fluxes.

Flux IDs
~~~~~~~~

The flux IDs used are:

.. list-table::
   :header-rows: 1
   :widths: 20 60

   * - Flux ID
     - Description
   * - ``tau``
     - Momentum flux
   * - ``h_0``
     - Sensible heat flux
   * - ``e_0``
     - Latent heat flux
   * - ``fc2``
     - CO₂ flux

Quality Measures
~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 15 75

   * - Code
     - Description
   * - ``qmmnw``
     - Maximum amount of vertical wind after wind field correction
   * - ``qmitt``
     - Difference between calculated and measured ITC of temperature
   * - ``qmitw``
     - Difference between calculated and measured ITC of vertical wind
   * - ``qmfkf``
     - Fraction of footprint in the area of interest
   * - ``qmfkx``
     - Distance of the point of maximum footprint PDF

Example Output
~~~~~~~~~~~~~~

::

    doy1 h1 m1 doy2 h2 m2 tau_mnw h_0_mnw e_0_mnw ... qmmnw qmitt ...
    180 12 00 180 12 30  0 0 0 ...  0.1943E-16   0.000       ...
    180 12 30 180 13 00  2 2 2 ...  0.7595E-16  0.8496      ...

Quality-Checked Fluxes
----------------------

The main output file contains quality-controlled flux data. Each line corresponds to one record, and the format is similar to the EC-PACK flux data file.

File Structure
~~~~~~~~~~~~~~

The first six columns give the start and end time of each record. Quantities copied from EC-PACK output carry the same names. Each column giving a quantity is followed by a column giving its uncertainty (denoted by prefixing the name with "d"). Some quantities are output once in the unit used by EC-PACK and once in a unit more common in literature.

Standard Output Variables
~~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 15 55

   * - Variable
     - Unit
     - Description
   * - ``DOY Hr Mn``
     - -
     - Start time (day of year, hour, minute)
   * - ``DOY Hr Mn``
     - -
     - End time (day of year, hour, minute)
   * - ``UStar_qc``
     - m/s
     - Friction velocity (quality controlled)
   * - ``dUStar_qc``
     - m/s
     - Uncertainty in friction velocity
   * - ``H_qc``
     - W/m²
     - Sensible heat flux (quality controlled)
   * - ``dH_qc``
     - W/m²
     - Uncertainty in sensible heat flux
   * - ``LE_qc``
     - W/m²
     - Latent heat flux (quality controlled)
   * - ``dLE_qc``
     - W/m²
     - Uncertainty in latent heat flux
   * - ``Fc_qc``
     - μmol/m²/s
     - CO₂ flux (quality controlled)
   * - ``dFc_qc``
     - μmol/m²/s
     - Uncertainty in CO₂ flux
   * - ``Flag_H``
     - -
     - Quality flag for sensible heat flux (0=good, 1=suspicious, 2=bad)
   * - ``Flag_LE``
     - -
     - Quality flag for latent heat flux
   * - ``Flag_Fc``
     - -
     - Quality flag for CO₂ flux
   * - ``Flag_tau``
     - -
     - Quality flag for momentum flux

Meteorological Variables
~~~~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 15 55

   * - Variable
     - Unit
     - Description
   * - ``WS_qc``
     - m/s
     - Mean wind speed
   * - ``WD_qc``
     - deg
     - Mean wind direction
   * - ``T_air_qc``
     - °C
     - Mean air temperature
   * - ``RH_qc``
     - %
     - Mean relative humidity
   * - ``P_air_qc``
     - kPa
     - Mean air pressure
   * - ``VPD_qc``
     - kPa
     - Vapor pressure deficit
   * - ``Rn_qc``
     - W/m²
     - Net radiation (if available)

Turbulence Statistics
~~~~~~~~~~~~~~~~~~~~~

.. list-table::
   :header-rows: 1
   :widths: 20 15 55

   * - Variable
     - Unit
     - Description
   * - ``var_u``
     - m²/s²
     - Variance of u wind component
   * - ``var_v``
     - m²/s²
     - Variance of v wind component
   * - ``var_w``
     - m²/s²
     - Variance of w wind component
   * - ``var_T``
     - K²
     - Variance of temperature
   * - ``cov_uw``
     - m²/s²
     - Covariance u'w'
   * - ``cov_vw``
     - m²/s²
     - Covariance v'w'
   * - ``cov_wT``
     - K⋅m/s
     - Covariance w'T'
   * - ``TKE``
     - m²/s²
     - Turbulent kinetic energy

Example Output
~~~~~~~~~~~~~~

::

    DOY Hr Mn DOY Hr Mn     UStar_qc        dUStar_qc       ...
    -   -  -  -   -  -      [m/s]           [m/s]           ...
    180 12  0 180 12 30     0.64861         0.29180E-01     ...
    180 12 30 180 13  0     0.45555         0.33961E-01     ...

Additional Output Files
-----------------------

Interval File
~~~~~~~~~~~~~

Contains time interval information for each averaging period. Format::

    180 12  0 180 12 30
    180 12 30 180 13  0
    180 13  0 180 13 30

Log Files
~~~~~~~~~

Processing logs contain detailed information about:

- Processing progress and timing
- Error messages and warnings  
- Configuration settings used
- Data statistics and summaries
- Quality control results summary

NetCDF Output
~~~~~~~~~~~~~

When NetCDF output is enabled, EC-PeT can generate CF-compliant NetCDF files containing:

- All flux and meteorological variables
- Complete metadata and units
- Quality flags and uncertainty estimates
- Processing history and configuration
- Coordinate information

The NetCDF format provides:

- **Self-describing files**: Metadata included in file
- **Standard compliance**: CF conventions for atmospheric data
- **Tool compatibility**: Compatible with analysis tools like MATLAB, Python, R
- **Compression**: Efficient storage of large datasets

CSV Output
~~~~~~~~~~

For users preferring spreadsheet-compatible formats, CSV output includes:

- All numerical data in comma-separated format
- Header row with variable names and units
- Quality flags as separate columns
- Compatible with Excel, R, Python pandas

Custom Output Formats
~~~~~~~~~~~~~~~~~~~~~

EC-PeT supports plugin-based output formats for specialized applications:

- **AmeriFlux format**: For submission to AmeriFlux network
- **FLUXNET format**: For FLUXNET data products
- **Site-specific formats**: Custom formats for specific research programs
- **Database formats**: Direct output to SQL databases

Data Visualization
------------------

EC-PeT can generate diagnostic plots for quality assessment:

Time Series Plots
~~~~~~~~~~~~~~~~~

- Flux time series with quality flags
- Meteorological variable time series  
- Quality measure time series
- Gap identification plots

Statistical Plots
~~~~~~~~~~~~~~~~~

- Flux footprint plots
- Wind rose diagrams
- Quality statistics histograms
- Correlation matrices
- Spectral analysis plots

Quality Assessment Plots
~~~~~~~~~~~~~~~~~~~~~~~~

- Flag frequency distributions
- Uncertainty vs. flux magnitude
- Seasonal quality patterns
- Diurnal quality patterns

Output File Management
----------------------

File Naming Conventions
~~~~~~~~~~~~~~~~~~~~~~~

EC-PeT uses standardized file naming conventions:

- ``SITE_YYYY_flux.dat``: Main flux file
- ``SITE_YYYY_qc_pre.dat``: Preprocessor quality control
- ``SITE_YYYY_qc_post.dat``: Postprocessor quality control  
- ``SITE_YYYY_log.txt``: Processing log
- ``SITE_YYYY_config.conf``: Configuration used

Directory Structure
~~~~~~~~~~~~~~~~~~~

Recommended output directory structure::

    output/
    ├── flux/           # Main flux files
    ├── qc/             # Quality control files  
    ├── logs/           # Processing logs
    ├── plots/          # Diagnostic plots
    └── metadata/       # Configuration and metadata

Data Integrity
~~~~~~~~~~~~~~

EC-PeT ensures data integrity through:

- **Checksums**: MD5 checksums for all output files
- **Version tracking**: Software version in all outputs
- **Audit trails**: Complete processing history
- **Backup options**: Automatic backup of critical files

File Compression
~~~~~~~~~~~~~~~

Large output files can be automatically compressed:

- **gzip compression**: Reduces file size by 60-80%
- **Selective compression**: Only large files compressed
- **Transparent access**: Compressed files readable by most tools
- **Archive formats**: TAR archives for long-term storage