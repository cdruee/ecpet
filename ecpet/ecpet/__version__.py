#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import os
from datetime import datetime


def srcdate():
    dirdate = os.path.getmtime('.')
    date = datetime.fromtimestamp(dirdate).strftime('%Y%m%d_%H%M')
    return date


__title__ = 'ecpet'
__description__ = 'A modern eddy-covariance software based on EC-PACK.'
__url__ = 'https://meteo.uni-trier.de/ec-pet/'
__release__ = '2.0.0-alpha9'  # +'+srcdate()
__author__ = u'Clemens Drüe'
__author_email__ = 'druee@uni-trier.de'
__license__ = 'European Union Public Licence 1.2 (EUPL-1.2)'
__copyright__ = 'Copyright 2018-2023 Clemens Drüe, Universität Trier'
