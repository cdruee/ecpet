# -*- coding: utf-8 -*-
"""
Created on Thu Feb 22 21:31:22 2018

@author: clemens
"""


import logging
import warnings

import numpy as np

#
#  optional : inter-tread communication
#
try:
    #  from wx.lib.pubsub import pub
    from pubsub import pub
    have_com = True
except ImportError:
    pub = None
    have_com = False

logger = logging.getLogger(__name__)

#
# globals
#
#
# project stages:
stages = ['start', 'pre', 'plan', 'flux', 'post', 'out']
#
# slow variables
refvar = ['pp', 'tc', 'rh']
# corresponding config name stems
refstem = {'pp': 'Pref', 'rh': 'RelHum', 'tc': 'Tref'}
#
# fast variables
metvar = ['ux', 'uy', 'uz',
          'co2', 'h2o', 'ts',
          'pres', 'tcoup']
diavar = ['diag_csat',
          'diag_irga']
var = metvar+diavar
specvar = ['q', 'qco2']
ecvar = metvar+specvar
# corresponding flag name stems (metvar)
val = {'ux': 'ux_', 'uy': 'uy_', 'uz': 'uz_',
       'co2': 'co2', 'h2o': 'h2o', 'ts': 'ts_',
       'pres': 'prs', 'tcoup': 'tc_'}
# corresponding config name stems (var)
stem = {'ux': 'U', 'uy': 'V', 'uz': 'W',
        'co2': 'CO2', 'h2o': 'Humidity', 'ts': 'Tsonic',
        'pres': 'Press', 'tcoup': 'Tcouple',
        'diag_csat': 'diag', 'diag_irga': 'agc'}

#
# flux values ("physical quantities")
#
qpvar = ['rhoson', 'rhocoup',
         'meanw', 'vectwind', 'dirfrom'
         'hson', 'hcoup', 'ecov', 'ewebb', 'esum',
         'ustar', 'tausum',
         'fco2', 'fco2webb', 'fco2sum']
qpname = {'rhoson': 'RhoSon', 'rhocoup': 'RhoTc',
          'meanw': 'Wnorot', 'vectwind': 'U_vect', 'dirfrom': 'U_dir',
          'hson': 'HSonic', 'hcoup': 'HTc',
          'ecov': 'LvEcov', 'ewebb': 'LvEWebb', 'esum': 'SumLvE',
          'ustar': 'Ustar', 'tausum': 'Tau',
          'fco2': 'FCO2cov', 'fco2webb': 'FCO2Webb', 'fco2sum': 'SumFCO2'}
qpunit = {'rhoson': '[kg/m^3]', 'rhocoup': '[kg/m^3]',
          'meanw': '[m/s]', 'vectwind': '[m/s]', 'dirfrom': '[deg]',
          'hson': '[W/m^2]', 'hcoup': '[W/m^2]',
          'ecov': '[W/m^2]', 'ewebb': '[W/m^2]', 'esum': '[W/m^2]',
          'ustar': '[m/s]', 'tausum': '[N/m^2]',
          'fco2': '[kg/m^2/s]', 'fco2webb': '[kg/m^2/s]', 'fco2sum': '[kg/m^2/s]'}

# postprocessor variables
flx = ['tau', 'h_0', 'e_0', 'fc2']

# internal storage variable names and units
#
intvar = ['year', 'doy', 'hhmm', 'sec']+var
# units
intunit = {'year': '-', 'doy': '-', 'hhmm': '-', 'sec': '-',
           'ux': 'm/s', 'uy': 'm/s', 'uz': 'm/s',
           'co2': 'mg/m^3', 'h2o': 'g/m^3', 'ts': 'C',
           'pres': 'Press', 'tcoup': 'C',
           'diag_csat': '-', 'diag_irga': '-'}
intstem = stem.copy()
intstem.update({'hhmm': 'Hourmin', 'doy': 'Doy',
                'sec': 'sec', 'year': 'year'})
# build names of config tokens to read
intnamkey = {x: intstem[x]+'_var' for x in intvar}

#
# qc test ids
tst = ['spk', 'res', 'drp', 'lim', 'mom', 'dis', 'nst', 'lag',
       'chr', 'mad', 'fws', 'cot', 'bet', 'vst', 'ftu', 'srv', 'cmx']
pts = ['mnw', 'itc', 'exs', 'fkm', 'exe']
# qc test measurer ids
qmn = ['qmnan', 'qmspk', 'qmebi', 'qmcon', 'qmskw', 'qmkrt',
       'qmtrs', 'qmvrn', 'qmred', 'qmrnu', 'qmrnv',
       'qmrns', 'qmlag', 'qmcsp', 'qmrat', 'qmmsp', 'qmfwd',
       'qmtrd', 'qmbdv', 'qmbpp', 'qmbpq', 'qmbpi', 'qmbpx',
       'qmvst', 'qmftu', 'qmsrv', 'qmcmx']
q2n = ['qmmnw', 'qmitu', 'qmitw', 'qmitq', 'qmitt', 'qmfkf', 'qmfkx']
#
# config group name prefixes
sonprefix = 'SonCal.'
coupprefix = 'CoupCal.'
hygprefix = 'HygCal.'
co2prefix = 'Co2Cal.'
parprefix = 'par.'
qc_prefix = 'qcconf.'
sccprefix = 'slowfmt.'
fccprefix = 'fastfmt.'
#
# physical constants
Kelvin = 273.15      # Kelvin - Celsius offset
cp = 1004.         # specific heat of dry air (J/(kgK))
g = 9.81           # standard gravity (m/s²)
kappa = 0.4        # von-Karman constant
l_v = 2.50E6       # evaporation heat of water (J/kg)
pnull = 100000.     # potential temperature reference pressure (Pa)
r_l = 287.         # gas constant of dry air
r_v = 461.         # gas constant of water vapor
r_gas = 8314.      # Universal gas constant (J/kmol.K)
omega = 7.2921E-5  # earth rotation frequency (1/s)
FracO2 = 0.21      # fraction of O2 molecules in air (1)
M_O2 = 32.         # molecular weight of oxygen (g/mol)
M_air = 28.966     # molecular weight of dry air (g/mol)
M_vapour = 18.016  # molecular weight of water vapour (g/mol)

#
# mathematical constants
pi = 3.141592654
deg2rad = pi/180.
#
# other constants
GammaR = 403.      # gamma*R Constant in correction of sonic temperature
# for cross-wind (part of the Schooten correction)
# m^2 s^-2 K^-1
Epsilon = 1.E-30   # Infinitesimal small number

# ----------------------------------------------------------------
#
# Constants to characterize types of measurement apparatus, all starting
# with ''Ap''
#


def code_ap(i):
    ap = ['Undefined',       #  0
          'ApCSATSonic',     #  1
          'ApTCouple',       #  2
          'ApCampKrypton',   #  3
          'ApPt100',         #  4
          'ApPsychro',       #  5
          'ApSon3Dcal',      #  6
          'ApMierijLyma',    #  7
          'ApLiCor7500',     #  8
          'ApKaijoTR90',     #  9
          'ApKaijoTR61',     # 10
          'ApGillSolent',    # 11
          'ApGenericSonic']  # 12
    i = int(i)
    if i not in range(len(ap)):
        i = 0
    logger.insane('code Ap {:d}: "{:s}"'.format(i, ap[i]))
    return ap[i]

# ----------------------------------------------------------------
# ----------------------------------------------------------------
#
#
# utility functions
#
# ----------------------------------------------------------------
#
# announce stage in gui progress dialog
#

global progress_state
progress_state = 0.

def progress_stage(stage):
    if have_com:
        pub.sendMessage('stage', msg=stage)
    logger.normal('[==== Entering stage: {:6s} ====]'.format(stage))

def progress_reset():
    progress_percent(0.)

def progress_percent(perc):
    global progress_state
    progress_state = perc
    if have_com:
        pub.sendMessage('progress', msg=perc)
    #else:
    logger.normal('[---- Stage progress: {:6.2f} ----]'.format(
        float(progress_state)))


def progress_pulse():
    if have_com:
        pub.sendMessage('pulse')


def progress_increment(perc):
    global progress_state
    progress_state += perc
    if have_com:
        pub.sendMessage('increment', msg=perc)
    #else:
    logger.normal('[---- Stage progress: {:6.2f} ----]'.format(
        float(progress_state)))


def progress_info(txt):
    if have_com:
        pub.sendMessage('info', msg=txt)
    logger.normal('[---- progress info : {:6s} ----]'.format(txt))


def progress_done():
    global progress_state
    progress_state = 100.
    if have_com:
        pub.sendMessage('done')
    #else:
    logger.normal('[==== Stage finished. ====]')


#
# conditionally quote a string
#
def escape(string, chars=' ,'):
    #    res = re.escape(string)
    res = ''
    for x in string:
        if x in chars:
            res += '\\'+x
        else:
            res += x
    return res
#


def unescape(string, chars=' ,'):
    #    res = re.escape(string)
    inp = string
    res = ''
    while len(inp) > 0:
        #        print(inp)
        for c in chars:
            if inp.startswith('\\'+c):
                res += c
                inp = inp[2:]
                continue
        else:
            res += inp[0]
            inp = inp[1:]
    return res


def str_to_bool(string):
    if (isinstance(string, (str, bytes)) and
            str(string).upper() in ['Y', 'YES', 'T', 'TRUE', '.TRUE.']):
        res = True
    elif (isinstance(string, (str, bytes)) and
          str(string).upper() in ['N', 'NO', 'F', 'FALSE', '.FALSE.']):
        res = False
    else:
        res = bool(int(float(string)))
    return res


def bool_to_str(x):
    if not isinstance(x, bool):
        logger.error('val %s is not bool' % x)
        raise TypeError
    if x:
        string = 'T'
    else:
        string = 'F'
    return string


def quote(string, always=False, required=False):
    '''
    conditionally quote string

    :param string: string to quote
    :param always: always quote, regeardless of content [False]
    :param required: only quote if quoting protects characters that nedd escaoing [False]

    :returns: quoted string
    :rtype: str

    By default, numbers are not quoted, non-numeric strings are quoted
    '''
    # convert None to empty string
    if string is None:
        string = ''
    # format known types
    elif isinstance(string, int):
        string = '{:d}'.format(string)
    elif isinstance(string, float):
        string = '{:f}'.format(string)
    elif isinstance(string, bool):
        string = bool_to_str(string)
    # format anything else using format()
    elif not isinstance(string, str):
        string = format(string)
    # test if we have a number string
    try:
        float(string)
    except ValueError:
        number = False
    else:
        number = True
    if escape(string) != string:
        special = True
    else:
        special = False
    if always or (not number and not required) or special:
        return '"'+string+'"'
    else:
        return string
#
# remove quotes around a string
#


def unquote(string):
    if string.startswith('"') and string.endswith('"'):
        string = string[1:-1]
    elif string.startswith('\'') and string.endswith('\''):
        string = string[1:-1]
    return string
# ----------------------------------------------------------------
#
# remove quotes around a string
#


def uncomment(string):
    for sep in ['#', '//']:
        if sep in string:
            string = string.split(sep, 1)[0]
    return string
# ----------------------------------------------------------------
#
# remove quotes around a string
#


def isglob(string):
    if ('*' in string or
        '?' in string or
            ('[' in string and ']' in string)):
        return True
    else:
        return False
# ----------------------------------------------------------------
#
# get subset of a dict
# (https://www.safaribooksonline.com/library/view/python-cookbook-2nd/0596007973/ch04s14.html)
#


def sub_dict(somedict, somekeys, default=None):
    return dict([(k, somedict.get(k, default)) for k in somekeys])
# ----------------------------------------------------------------
#
# convert between degrees (float) into degree/minutes/seconds
#


def deg2dms(deg):
    m, s = divmod(deg*3600, 60)
    d, m = divmod(m, 60)
    return d, m, s


def dms2deg(d, m, s):
    deg = float(d) + float(m)/60. + float(s)/3600.
    return deg
# ----------------------------------------------------------------
#
# break cvs(TOA5) line into fields
#


def getfields(line):
    #
    #  split line read from file into fields
    #
    line = str(line).replace('\n', '')
    fields = line.split(',')
    for i in range(0, len(fields)):
        fields[i] = fields[i].replace('"', '')
    return fields
# ----------------------------------------------------------------
#
# convert string to time interval
#


def string_to_interval(string):
    suffix = ''
    try:
        interval = float(string)
    except ValueError:
        if string is None or len(string) <= 1:
            raise ValueError(
                'missing number in time interval string: %s' % string)
        else:
            suffix = string[-1]
            number = string[:-1]
        try:
            interval = float(number)
        except ValueError:
            raise ValueError(
                'incomprehensible time interval string: %s' % number)
    if suffix == '':
        # seconds (implicit)
        factor = 1
    elif suffix == 's':
        # seconds (explicit)
        factor = 1
    elif suffix == 'm':
        # minutes
        factor = 60
    elif suffix == 'h':
        # hours
        factor = 3600
    elif suffix == 'd':
        # days
        factor = 86400
    elif suffix == 'w':
        # weeks
        factor = 7*86400
    else:
        logger.insane('s', suffix)
        raise ValueError(
            'unkown time unit "%s" in time interval string: %s' % (suffix, string))
    return factor*interval

# -----------------------------------------------------------------------
#
# calculate amount (length) of a vector
# input:
#   x: 1-dimensional vector (list, tuple, np.array or DataFrame)
# returns:
#   amount (float)
#


def amount(x):
    # concert argument to array
    try:
        x = np.array(x)
    except (TypeError, ValueError):
        logger.error('argument does not coerce to array')
        raise TypeError
    # check if argument is a vector
    if len(x.shape) != 1:
        logger.error('argument does not coerce to vector')
        raise TypeError
    # calculate amount
    return np.sqrt((x*x).sum())

# -----------------------------------------------------------------------
#
# Find nearest value in numpy array
# https://stackoverflow.com/a/2566508
#


def find_nearest(array, value):
    idx = (np.abs(array-value)).argmin()
    return array[idx]


# -----------------------------------------------------------------------
#
# Calculate the specific humidity of wet air
# Inputs
#      Rhov : Density of air (kg/m^3)
#      T    : Temperature (K)
#      P    : Pressure (Pa)
# Returns
#      Specific humidity (kg/kg)
def spechum(RhoV, T, P):
    if not (np.isnan(RhoV) or np.isnan(T) or np.isnan(P)):
        RhoWet = rhowet(RhoV, T, P)  # [kg/m^3]
        q = RhoV/RhoWet            # [kg/kg]
    else:
        q = np.nan
    return q


# -----------------------------------------------------------------------
#
# Calculate the specific CO2 concentration of wet air
# INPUTS
#      RhoCO2 : Density of CO2 (kg/m^3)
#      Rhov : Density of air (kg/m^3)
#      T    : Temperature (K)
#      P    : Pressure (Pa)
# Returns
#      Specific CO2 (kg/kg)
def specco2(RhoCO2, RhoV, T, P):
    if not (np.isnan(RhoV) or np.isnan(RhoCO2) or np.isnan(T) or np.isnan(P)):
        RhoWet = rhowet(RhoV, T, P)       # [kg/m^3]
        qc = RhoCO2/RhoWet              # [kg/kg]
    else:
        qc = np.nan
    return qc

# -----------------------------------------------------------------------
#


def rhodry(RhoV, T, P):
    #
    # Calculate the density of dry air component in wet air
    # Via Dalton's law : Pressure is sum of partial pressures :
    # P = RhoV*Rv*T + RhoD*Rd*T
    # Inputs
    #      Rhov : Density of air (kg/m^3)
    #      T    : Temperature (K)
    #      P    : Pressure (Pa)
    # Returns
    #      Density of dry part of air (kg/m^3)
    if not (np.isnan(RhoV) or np.isnan(T) or np.isnan(P)):
        if P < 10000.:
            logger.error('P = {:f} seems to be not given in Pa'.format(P))
            raise ValueError
        if T < 150.:
            logger.error('T = {:f} seems to be not given in K'.format(T))
            raise ValueError
        r = P/(r_l*T) - RhoV*r_v/r_l	  # [kg m^{-3}]
    else:
        r = np.nan
    return r

# -----------------------------------------------------------------------
#


def rhowet(RhoV, T, P):
    #
    # Calculate the density of wet air
    # Inputs
    #      Rhov : Density of air (kg/m^3)
    #      T    : Temperature (K)
    #      P    : Pressure (Pa)
    # Returns
    #      Density of wet air (kg/m^3)
    if not (np.isnan(RhoV) or np.isnan(T) or np.isnan(P)):
        r = rhodry(RhoV, T, P) + RhoV  # [kg m^{-3}]
    else:
        r = np.nan
    return r

# -----------------------------------------------------------------------
#


def lvt(T):
    #
    # Calculate the latent heat of vaporization
    # Inputs
    #       T  : temperature (K)
    # Returns
    #       latent heat of vaporization  (J/kg)
    #
    # Arnold Moene (EC-Pack) Source?
    # lv = (2501 - 2.375*(T-273.15))*1.0E3
    #
    # Henderson‐Sellers (1984) DOI: 10.1002/qj.49711046626
    #
    lv = 1.91846E6*(T/(T-33.91))**2
    #
    return lv


# -----------------------------------------------------------------------
#
def cpt(T):
    #
    # Calculate the specific heat of dry air
    # Inputs
    #     T  : temperature (K)
    # Returns
    #     specific heat of dry air (J/(kg*K))
    # Source
    #     equation (A20) in Garrat, J.R., 1992. 'The Atmospheric Boundary
    #     layer', Cambridge University Press
    c_p = 1005 + ((T - 250) ** 2.0) / 3364

    return c_p
#
# -----------------------------------------------------------------------


def fint(x):
    #
    # convert flag value to int respecting nan
    # Inputs
    #     x  : flag value as float
    # Returns
    #     flag value as int
    # Remarks:
    #     np.nan is converted to -1
    if np.isfinite(x):
        i = int(x)
    else:
        i = -1
    return i
#
# -----------------------------------------------------------------------


def allnanok(fun, arg):
    '''
    Suppresses the warning "RuntimeWarning: All-NaN axis encountered"
    if all values are NaN in the argument to a numpy nan* function.
    The result np.nan is accepted silently

    Parameters
    ----------
    fun : FUNCTION
        a function call to np.nan(min|max|median|mean|...)
    arg : ARRAY-LIKE
        argument to `fun`

    Returns
    -------
    res : FLOAT
        result of the function call
    '''
    with warnings.catch_warnings():
        for x in ['All-NaN slice encountered',
                  'All-NaN axis encountered',
                  'Degrees of freedom .. 0 for slice',
                  'Mean of empty slice',
                  ]:
            warnings.filterwarnings(action='ignore', message=x)
        try:
            # if type(arg) is pd.DataFrame:
            res = fun(arg)
            # else:
            #     res = fun(pd.to_numeric(arg, ))
        except ValueError:  # raises if arg is empty array
            res = np.nan
        except Exception as e:
            print(type(arg))
            print(arg)
            raise e
    return res
#
# -----------------------------------------------------------------------


def safe_len(arg):
    """
    safely get number of lines in Dataframe or array,
    returning zero if `arg` does not have an attribute `len`

    :param arg: object to inspect

    :return: integer
        number of lines in DataFrame,
        if `arg` has attribute `len`, else 0
    """
    try:
        n = len(arg)
    except TypeError:
        logger.error('argument is has no len attribute')
        n = 0
    return n
#
# -----------------------------------------------------------------------


def intersect_lists(list1: list, list2: list):
    """
    intersect elements of two lists,
    maintaining the order of elements as in the first list
    :param list1: list-like
    :param list2: list like
    :return: list of elements contained both in `list1` and `list2`
    """
    re = sorted(set(list1).intersection(set(list2)),
                key=lambda x: list1.index(x))
    return re
