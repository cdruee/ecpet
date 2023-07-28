#!/usr/bin/python
# -*- coding: utf-8 -*-

import argparse
import logging
import os

from . import ecutils as ec
from . import ecpost
from . import ecpack
from . import ecplan
from . import ecpre
from . import ecdb
from . import ecconfig
from . import ecfile


# ----------------------------------------------------------------
#
#  convert column numbers into column names
#
def check_raw_columns(conf):
    rawformat = conf.get('RawFormat', kind='str')
    #
    # default -- toa5
    if rawformat == 'toa5':
        #
        slownams = [ec.sccprefix+ec.refstem[x]+'_nam' for x in ec.refvar]
        fastnams = [ec.fccprefix+ec.stem[x]+'_nam' for x in ec.var]
#    print(slownams+fastnams)
        numnams = sum([len(conf.get(x)) != 0 for x in slownams+fastnams])
        slowcols = [ec.sccprefix+ec.refstem[x]+'_col' for x in ec.refvar]
        fastcols = [ec.fccprefix+ec.stem[x]+'_col' for x in ec.var]
#    print(slowcols+fastcols)
        numcols = sum([len(conf.get(x)) != 0 for x in slowcols+fastcols])
        #
        if numnams > 0:
            if numcols == 0:
                logging.debug('toa5 columns given by column names')
            else:
                logging.warning('toa5 columns given by both names and' +
                                ' numbers: numbers will be ignored!')
        elif numnams == 0 and numcols > 0:
            logging.debug('toa5 columns given by column numbers')
            #
            # test fast and slow data seperatedly
            #
            sf = [
                ['RawSlowData',
                 [ec.sccprefix+ec.refstem[x]+'_col' for x in ec.refvar],
                 ],
                ['RawFastData',
                 [ec.fccprefix+ec.stem[x]+'_col' for x in ec.var],
                 ]
            ]
            #
            # for each pass (slow/fast data) get name of the
            #    config paramters for file list (filepar)
            #    and column numbers (colpar) from the list above
            #
            for filepar, colpar in sf:
                h = []
                #
                # get the header for each file
                #
                rawdir = conf.get('RawDir', kind='str')
                for ff in [os.path.join(rawdir, x) for x in conf.get(filepar)]:
                    logging.insane('scanning file "'+ff+'"')
                    hh = ecfile.toa5_get_header(ff)
                    hh['dbcolumn'] = [ecdb.dbcolumn_name(hh['column_names'][x],
                                                         hh['column_units'][x],
                                                         hh['column_sampling'][x])
                                      for x in range(hh['column_count'])]
                    h.append(hh)
                #
                #  extract the column numbers
                #
                colnum = [conf.get(x, kind='int') for x in colpar]
                #
                #  for each column used (number >0 ) get the
                #  corresponding name from each file header
                #  and count how many different names we get
                #
                colnam = [None]*len(colnum)
                for i in range(len(colnum)):
                    if colnum[i] > 0:
                        try:
                            colnams = set(hh['dbcolumn'][colnum[i]-1]
                                          for hh in h)
                        except ValueError:
                            logging.error('column "{:s}" ({:d}) is missing in one or more files'.format(
                                colpar[i], i+1,))
                            raise ValueError
                        if len(colnams) > 1:
                            logging.error('column "{:s}" ({:d}) has different names : {:s}'.format(
                                colpar[i], i+1, ', '.join(colnams)))
                            raise ValueError
                        elif len(colnams) != 1:
                            logging.error('column "{:s}" ({:d}) not found in any file'.format(
                                colpar[i], colnum[i]))
                            raise ValueError
                        #
                        #  if name is unique remember ist
                        #
                        colnam[i] = list(colnams)[0]
                #
                #  store column names in config
                #
                for i in range(len(colnum)):
                    if colnam[i] is not None:
                        nampar = colpar[i].replace('_col', '_nam')
                        conf.put(nampar, '"{:s}"'.format(colnam[i]))
                        logging.debug(
                            'added to config: {:s} = {:s}'.format(nampar, colnam[i]))
                    conf.put(colpar[i], '')
        else:
            logging.debug(
                'toa5 columns not given (numbers {:d}, names {:d})'.format(numcols, numnams))
            raise ValueError

    return conf

# ----------------------------------------------------------------
#
#  read the raw data into sqlite database
#


def read_raw_data(conf):
    nproc = conf.get('nproc', kind='int')
    # default -- toa5
    if conf.get('RawFormat', kind='str') == 'toa5':
        fd = conf.get('RawDir', kind='str')
        ff = conf.get('RawFastData', kind='str', unlist=False)
        if len(ff) > 0:
            infiles = [os.path.join(fd, x) for x in ff]
            ecdb.ingest(infiles, nproc=nproc, station_name='raw',
                        table_name='fast', progress=90)
        ec.progress_percent(95)
        fs = conf.get('RawSlowData', kind='str', unlist=False)
        if len(fs) > 0:
            infiles = [os.path.join(fd, x) for x in fs]
            ecdb.ingest(infiles, nproc=nproc, station_name='raw',
                        table_name='slow', progress=4)
        ec.progress_percent(99)
    else:
        logging.critical('RawFormat "{:s}" not implemented'.format(
            conf.get('RawFormat', kind='str')))
        raise ValueError


# ----------------------------------------------------------------
#
# get time processing interval
#
def get_start_end(conf):
    # if time interval is undefined by config:
    db = conf.get('DateBegin', kind="str")
    de = conf.get('DateEnd', kind="str")
    if len(db) == 0 or len(de) == 0:
        # autodetect time interval to process from raw data files
        logging.info('auto-detecting time range ...')
        date_begin, date_end = ecdb.retrieve_time_range('raw', 'fast')
        if len(db) == 0:
            conf.put('DateBegin', date_begin.strftime('%Y-%m-%d %H:%M'))
        if len(de) == 0:
            conf.put('DateEnd', date_end.strftime('%Y-%m-%d %H:%M'))
        logging.info(' ... detected time range  "{:s}" - "{:s}"'.format(
            conf.get('DateBegin'), conf.get('DateEnd')))
    else:
        logging.info('processing data time range "{:s}" - "{:s}"'.format(
            conf.get('DateBegin'), conf.get('DateEnd')))
    return conf

# ----------------------------------------------------------------
#   stage-driver routines
# ----------------------------------------------------------------

def collectdata(conf):
    '''
    read all data files given in config into database file
    this makes finding, sorting and deduplicating of the
    data obsolete (done by the database)
    '''

    # expand filenam globbing patterns (e.g. "*ts*")
    conf1 = ecconfig.glob(conf)

    # try to get get time interval to process
    db = conf1.get('DateBegin', kind="str")
    de = conf1.get('DateEnd', kind="str")
    logging.debug('DateBegin:  "%s"' % db)
    logging.debug('DateEnd  :  "%s"' % de)

    # autodetect time interval to process if it is not specified
    if len(db) == 0 or len(de) == 0:
        time_range = ecfile.get_time_range(conf1.get('RawDir'),
                                           conf1.get('RawFastData', unlist=False))
        if len(db) == 0:
            conf1.put('DateBegin', time_range[0].strftime('%Y-%m-%d %H:%M'))
        if len(de) == 0:
            conf1.put('DateEnd', time_range[1].strftime('%Y-%m-%d %H:%M'))
        logging.info('auto-detected time range  "{}" - "{}"'.format(
            conf1.get('DateBegin'), conf1.get('DateEnd')))
    else:
        logging.info('requested data time range "{}" - "{}"'.format(
            conf1.get('DateBegin'), conf1.get('DateEnd')))
    # set progress display
    ec.progress_percent(1)

    # check if we hve the info we need
    conf2 = check_raw_columns(conf1)
    # set progress display
    ec.progress_percent(5)

    # call the reading routine
    read_raw_data(conf2)
    # set progress display
    ec.progress_percent(99)

    return conf2

# ----------------------------------------------------------------
#


def write_output(conf, intervals):
    '''
    write output to separate text files
    '''
    ecpre.flags1_to_file(conf, intervals)
    ec.progress_percent(25)
    ecpack.flux_to_file(conf, intervals)
    ec.progress_percent(50)
    ecpost.flags2_to_file(conf, intervals)
    ec.progress_percent(75)
    ecpost.output_to_file(conf, intervals)
    ec.progress_percent(99)

# ----------------------------------------------------------------
#


def process(conf, startat):
    '''
    main driver routine for data processing
    '''

    intervals = None
    # get the number of processes to run
    nproc = conf.get('nproc', kind='int')
    logging.info('using {:d} parallel processes'.format(nproc))

    # start processing at the desired stage
    if startat <= 0:
        logging.info('calling collectdata')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='start')
        conf = collectdata(conf)
#        ecdb.conf_to_db(conf)
        logging.info('finished collectdata')

    if startat <= 1:
        conf = get_start_end(conf)
        logging.info('calling preprocessor')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='pre')
        intervals = ecpre.preprocessor(conf)
        logging.info('finished preprocessor')
        logging.debug('{}'.format(intervals))
        ecdb.ingest_df(intervals, station_name='pre',
                       table_name='intervals', time_column='begin')
    if startat <= 2:
        conf = get_start_end(conf)
        if intervals is None:
            intervals = ecdb.retrieve_df(
                station_name='pre', table_name='intervals')
        logging.info('calling planar fit')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='plan')
        intervals = ecplan.planarfit(conf, intervals)
        logging.info('finished planar fit')
        ecdb.ingest_df(intervals, station_name='plan',
                       table_name='intervals', time_column='begin')
    if startat <= 3:
        conf = get_start_end(conf)
        if intervals is None:
            intervals = ecdb.retrieve_df(
                station_name='plan', table_name='intervals')
        logging.info('calling flux calclation')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='flux')
        intervals = ecpack.process_flux(conf, intervals)
        logging.info('finished flux calclation')
        ecdb.ingest_df(intervals, station_name='flux',
                       table_name='intervals', time_column='begin')
    if startat <= 4:
        conf = get_start_end(conf)
        if intervals is None:
            intervals = ecdb.retrieve_df(
                station_name='flux', table_name='intervals')
        logging.info('calling postprocessor')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='post')
        intervals = ecpost.postprocessor(conf, intervals)
        logging.info('finished postprocessor')
        ecdb.ingest_df(intervals, station_name='post',
                       table_name='intervals', time_column='begin')
    if startat <= 5:
        conf = get_start_end(conf)
        if intervals is None:
            intervals = ecdb.retrieve_df(
                station_name='post', table_name='intervals')
        logging.info('calling output')
        if ec.have_com:
            ec.pub.sendMessage('stage', msg='out')
        write_output(conf, intervals)
        logging.info('finished output')
        if ec.have_com:
            ec.pub.sendMessage('done')
        ecdb.mark_finished()


# ----------------------------------------------------------------
#
# user interface
#
def cli():

    parser = argparse.ArgumentParser(
        description='EC-PeT Engine')
    parser.add_argument('-p', '--processes', dest='nproc', metavar='NUM',
                        nargs='?', default=0,
                        help='number of parallel processes to run [0=auto]')
    parser.add_argument('-s', '--stage', dest='stage', metavar='STAGE',
                        choices=ec.stages, nargs='?', default='start',
                        help='(re)start at processing stagerun %(default)')
    parser.add_argument(dest='conf', metavar='FILE',
                        help='use configuration file FILE')
    verb = parser.add_mutually_exclusive_group()
    verb.add_argument('-v', dest='verbose', action='count',
                      help='increase output verbosity (i.e. debug level)')
    verb.add_argument('-q', dest='quiet', action='count',
                      help='decrease output verbosity')
    args = parser.parse_args()

    logging_levels = [logging.CRITICAL, logging.ERROR, logging.WARNING,
                      logging.NORMAL, logging.INFO, logging.DEBUG, logging.INSANE]
    logging_numeric = logging_levels.index(logging.NORMAL)
    if args.verbose is not None:
        logging_numeric = min(len(logging_levels)-1,
                              logging_numeric+args.verbose)
    elif args.quiet is not None:
        logging_numeric = max(0, logging_numeric-args.quiet)
    logging.root.setLevel(logging_levels[logging_numeric])
    logging.normal('logging level: {:s}'.format(
        logging.getLevelName(logging.root.getEffectiveLevel())))
    #
    logging.normal('')
    logging.normal('EC-PeT Data Processor')
    logging.normal('(c) 2018- Clemens Druee, Umweltmeteorologie, Uni Trier')
    logging.normal('')
    logging.normal('logging level: {:s}'.format(
        logging.getLevelName(logging.root.getEffectiveLevel())))
    #
    # get numeric value of stage to start at
    startat = ec.stages.index(args.stage)
    #
    conf_current = ecconfig.read_file(args.conf)
    conf = ecconfig.complete(conf_current)
    #
    ecdb.dbfile = os.path.join(conf.get('DatDir'), 'database.sqlite')
    logging.normal('using database file: {:s}'.format(ecdb.dbfile))
    #
    process(conf, startat)


# ----------------------------------------------------------------
#
# main call
#
if __name__ == "__main__":
    #
    #
    cli()
