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

import ecpet._version as lib

# Core dependencies (always required)
core_requires = [
    'numpy',
    'scipy',
    'pandas',
    'netCDF4',
    'python-dateutil',
    'requests',
]

# GUI dependencies (optional)
gui_requires = [
    'wxPython>=4.0',
    'matplotlib>=3.0',
    'Pypubsub',
    'pillow',
]

# All dependencies combined
full_requires = core_requires + gui_requires

setup(
    name = lib.__title__ ,
    description = lib.__description__,
    version = lib.__release__ ,
    packages = [lib.__title__] ,
    package_dir={lib.__title__: lib.__title__} ,
    test_suite='tests',
    entry_points={
        'console_scripts': [
            'ec-pet=ecpet.ecmain:main',
        ],
    },
    author = lib.__author__ ,
    author_email = lib.__author_email__ ,
    license = lib.__license__ ,
    url = lib.__url__ ,
    long_description=read('README'),

    # GUI dependencies as default (full installation by default)
    install_requires=full_requires,

    # Optional dependencies grouped by feature
    extras_require={
        'headless': [],  # lightweight option (removes GUI deps, but this is handled by install_requires)
        'minimal': [],   # alias for headless
        'core': [],      # another alias for minimal installation
        'gui': [],       # no extra deps needed since GUI is default
        'full': [],      # alias - no extra deps since full is default
        'all': [],       # another alias
    },

    keywords = ['eddy-covariance', 'data-analysis', 'atmospheric'],

    # Classification to help users understand installation options
    classifiers=[
        'Development Status :: 4 - Beta',
        'Environment :: Console',
        'Environment :: X11 Applications :: Qt',
        'Intended Audience :: Science/Research',
        'License :: OSI Approved',
        'Operating System :: OS Independent',
        'Programming Language :: Python :: 3',
        'Programming Language :: Python :: 3.7',
        'Programming Language :: Python :: 3.8',
        'Programming Language :: Python :: 3.9',
        'Programming Language :: Python :: 3.10',
        'Programming Language :: Python :: 3.11',
        'Topic :: Scientific/Engineering :: Atmospheric Science',
    ],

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
