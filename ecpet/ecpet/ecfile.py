# -*- coding: utf-8 -*-
"""
Created on Thu Feb 22 21:55:19 2018

@author: clemens
"""
import io
import os
import logging
import glob
import re
import hashlib
import pandas as pd
import csv
from .ecutils import getfields


# ----------------------------------------------------------------
#
# find files from pattern list
#
def find(path, names):
    # make names a non-empty list
    if names is None:
        names = ['']
    elif isinstance(names, str):
        names = [names]
    elif len(names) == 0:
        names = ['']
    # now iterate names
    file_list = []
    for name in names:
        pattern = os.path.join(path, name)
        logging.debug('searching for "%s"' % pattern)
        # if filename exists in RawDir
        if os.path.exists(pattern):
            # if it is a file -> use only this one
            if os.path.isfile(pattern):
                file_list = file_list+[name]
                logging.debug('found data file %s' % pattern)
            # if it is a dir -> use all files in this dir (but no recursion)
            elif os.path.isdir(pattern):
                new_list = os.listdir(pattern)
                logging.debug('found %i data files in %s' %
                              (len(new_list), pattern))
                for file in new_list:
                    file_list.append(os.path.join(name, file))
        # if RawDir/filename does not exist, assume its a glob pattern
        else:
            new_list = []
            for file in glob.glob(pattern):
                if os.path.isfile(file):
                    new_list.append(os.path.relpath(file, path))
            logging.debug('found %i data files matching %s' %
                          (len(new_list), pattern))
            file_list = file_list+new_list
    logging.debug('found %i files in total' % len(file_list))
    # check if files are in TOA5-format:
    toa5_list = [x for x in file_list if toa5_check(os.path.join(path, x))]
    logging.debug('found %i files in TOA5 format' % len(toa5_list))
    return toa5_list
# ----------------------------------------------------------------
#
# check if a file is in TOA5-format
#


def toa5_check(filename):
    try:
        with io.open(filename, 'r', encoding='latin1') as fid:
            # read header line 1
            magic = fid.read()[1:5]
    except IOError:
        logging.warning('Error reading file: '+filename)
        result = False
    else:
        if magic != 'TOA5':
            logging.debug('expected "TOA5", got %s' % str(magic))
            logging.warning('not a TOA5 file: '+filename)
            result = False
        else:
            result = True
    return result

# ----------------------------------------------------------------
#
# get TOA5-file header information
#


def toa5_get_header(filename):
    header = {}
    with io.open(filename, 'r') as fid:
        # read header line 1
        fields = getfields(fid.readline())
        header['station_name'] = fields[1]
        header['logger_name'] = fields[2]
        header['logger_serial'] = fields[3]
        header['logger_os'] = fields[4]
        header['logger_prog'] = fields[5]
        header['logger_sig'] = fields[6]
        header['table_name'] = fields[7]
        # read header line 2
        columns = getfields(fid.readline())
        columnnames = []
        for col in columns:
            columnnames.append(re.sub(r'[\(\)]', '_', col))
        header['column_count'] = len(columnnames)
        header['column_names'] = columnnames
        # read header line 3
        header['column_units'] = getfields(fid.readline())
        # read header line 4
        header['column_sampling'] = getfields(fid.readline())
    return header
# ----------------------------------------------------------------
#
# get checksum of TOA5-file
#


def toa5_get_hash(filename):
    blocksise = 128
    hasher = hashlib.md5()
    with open(filename, 'rb') as afile:
        buf = afile.read(blocksise)
        while len(buf) > 0:
            hasher.update(buf)
            buf = afile.read(blocksise)
    return hasher.hexdigest()
# ----------------------------------------------------------------
#
# get TOA5-file time information
#


def toa5_get_times(filename, count=False):
    with io.open(filename, 'rb') as fid:
        # skip header
        for i in range(4):
            fid.readline()
        first_line = fid.readline().decode()
        if count:
            n = 1
            for l in fid.readlines():
                last_line = l.decode()
                n += 1
        else:
            last_line = None
            offs = -100
            while last_line is None:
                fid.seek(offs, os.SEEK_END)
                lines = fid.readlines()
                if len(lines) > 1:
                    last_line = lines[-1].decode()
                else:
                    offs *= 2
        first = getfields(first_line)[0]
        last = getfields(last_line)[0]
        if count:
            info = [first, last, n]
        else:
            info = [first, last]
    return info

# ----------------------------------------------------------------
#
# get time information from a list of files
#
#


def get_time_range(d, fl):
    time_range = [pd.Timestamp.now(tz='UTC'), pd.to_datetime(
        '1970-01-01 00:00:00', utc=True)]
    files = [os.path.join(d, x) for x in fl]
    for f in files:
        fs = toa5_get_times(f)
        ft = [pd.to_datetime(x[0:16]+':00', utc=True) for x in fs]
        time_range[0] = min(time_range[0], ft[0])
        time_range[1] = max(time_range[1], ft[1])
    return time_range

# ----------------------------------------------------------------
#
# write TOA5-file header information
#


def toa5_put_header(file, header):
    with io.open(file, 'wb') as fid:
        csvwriter = csv.writer(fid, delimiter=',', quotechar='"',
                               quoting=csv.QUOTE_ALL)
        # read header line 1
        fields = ['TOA5',
                  header['station_name'],
                  header['logger_name'],
                  header['logger_serial'],
                  header['logger_os'],
                  header['logger_prog'],
                  header['logger_sig'],
                  header['table_name']]
        csvwriter.writerow([str(f) for f in fields])
        # read header line 2
        csvwriter.writerow([str(f) for f in header['column_names']])
        # read header line 3
        csvwriter.writerow([str(f) for f in header['column_units']])
        # read header line 4
        csvwriter.writerow([str(f) for f in header['column_sampling']])


# ----------------------------------------------------------------
#
# format numbers in Campbell Scientific TOA style
#
def cs_style(v):
    if type(v) == bytes:
        s = '"'+str(v).rstrip('0').rstrip('.')+'"'
    elif type(v) == str:
        s = '"'+v.rstrip('0').rstrip('.')+'"'
    elif type(v) == float:
        if (abs(v) < 0.001):
            s = '%15.10f' % v
        elif (abs(v) < 0.01):
            s = '%15.9f' % v
        elif (abs(v) < 0.1):
            s = '%15.8f' % v
        elif (abs(v) < 1.):
            s = '%15.7f' % v
        else:
            s = '%15.7g' % v
        if '.' in s:
            s = s.rstrip('0').rstrip('.')
    elif type(v) == int:
        s = '%15i' % v
    elif v is None:
        s = '"NAN"'
    else:
        s = str(v)
    return s.lstrip()
