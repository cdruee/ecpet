# EC-PeT
> elaboratio concursuum perturbationum Treverensis  
> (latin for "eddy-covariance software from Trier")

## Introduction

EC-PeT is a new software for processing turbulence measuremence from various different sonic anemometer and gas analyser combinations using the
[eddy-covariance](https://en.wikipedia.org/wiki/Eddy_covariance) method.
The software is witten in
[Python](https://en.wikipedia.org/wiki/Python_(programming_language)) and offers both

* a command-line interface for the experienced user that allows easy automation via scripting or planned tasks
* a graphicas user interface for novice users and easy adjustment of the most-used configuration parameters.

Its main engine is mostly a rewrite of the well known EC-PACK software. Hence, resluts are of rather
comparable to this software used in a large number of reaserch programs in the last two decades.

EC-PeT reads Campbell Scientific TOA5 files and stores its results in the same file formats as EC-PACK and EC-frame do. Other file formats will be added in the future.

During processing, data and configuration are stored in a project file that is a simple-structured [SQLite3](https://en.wikipedia.org/wiki/SQLite) database. This allows easy export of the results, even if the desired output format is not yet supported by EC-PeT itself (e.g. using [sqlitebrowser](https://sqlitebrowser.org/)).

## History

### Predecessors

The Program EC-PeT is an eddy-correlation software developed from eddy-correlation library **EC-PACK** and the quality control and quality assessment wrapper **EC-frame**.

**EC-PACK** was written by A. Moene and A. Van Dijk at
the Royal Netherlands Meteorological Institute
[(KNMI)](https://www.knmi.nl/home),
Utrecht University [Institute for Marine and Atmospheric Research (IMAU)](https://www.uu.nl/en/research/institute-for-marine-and-atmospheric-research-imau)
and Wageningen University group for
[meteorology and air quality](https://www.wur.nl/nl/Onderzoek-Resultaten/Leerstoelgroepen/Omgevingswetenschappen/Meteorologie-en-Luchtkwaliteit.htm).
EC-PACK calculates fluxes and their errors for every requested
interval and the selection of usable values is left to the
user upon his needs. It configured by a number of plain text files as sole
user interface and reads data from specially crafted
[NetCDF](https://www.unidata.ucar.edu/netcdf/) files.

**EC-frame**:
In course of the German project Terrestrrial Environmental Observatories
[(TERENO)](http://www.tereno.net) an automated strategy for
quality control and quality assessment (QC/QA) of continuous eddy-covariance
measurements was developed
[(publication)](https://doi.org/10.1016/j.agrformet.2012.09.006).
It uses the concept to assign a quality index to the results calculated
for each interval, i.e. each result is marked
by a flag the can take the following values:  
0 = good, 1 = suspicious, 2 = bad  
This scheme was implemented as a pre- and a postprocessor
around EC-PACK, called EC-frame, by C. Drüe at
University Trier chair for [environmental meteorology](http://klima.uni-trier.de),
togehter with a slight modification of EC-PACK.

### Need for something new

Users, especially novices like students, are getting less and less fmiliar
with working on the command line. In particular when four different executables
and a number of required configuration files of different sytles have
to be dealt with. In consequence, a graphical user interface allowing
to customize the most common parts of the configuration was developed.

At the same time, maintaining the code became increasingly tedious as
EC-PACK and EC-frame are written in
[FORTRAN](https://en.wikipedia.org/wiki/Fortran),
partly in fixed form and partly in free from and the
language standard varies between FORTRAN 77, Fortran 90, Fortran 95, and Fortran 2003.

In consequence it was decided to rewrite the entire code in Python 2/3
code using numpy and pandas libraries.

