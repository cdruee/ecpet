#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
"""

import os
from setuptools import setup

# Utility function to read the README file.
# Used for the long_description.  It's nice, because now 1) we have a top level
# README file and 2) it's easier to type in the README file than to put a raw
# string in below ...
def read(fname):
    return open(os.path.join(os.path.dirname(__file__), fname)).read()

import ecpet.__version__ as lib

setup(
    name = lib.__title__ ,
    description = lib.__description__,
    version = lib.__release__ ,
    packages = [lib.__title__] ,
    package_dir={lib.__title__: lib.__title__} ,
    test_suite='tests',
    license = lib.__license__ ,
    license_files = ['COPYING'],
    author = lib.__author__ ,
    author_email = lib.__author_email__ ,
    url = lib.__url__ ,
    long_description=read('README'),
    install_requires=[
        'numpy',
        'scipy',
        'pandas',
        'netCDF4',
        'python-dateutil',
    ],
    keywords = [],
    entry_points={
        'console_scripts': [
            'ecpet=ecpet:main',
        ],
    },
    package_data={
        'ecpet':[
            'default.conf',
            'images/*'
        ],

    },
)
