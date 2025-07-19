#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
"""

import os
from setuptools import setup

v = {}
v_path = os.path.join(*'ecpet/_version.py'.split('/'))
with open(v_path) as v_file:
    exec(v_file.read(), v)

# Force metadata version 2.2 for compatibility with older twine
import setuptools
setuptools._METADATA_VERSION = "2.2"

setup(
    name = v['__title__'] ,
    version = v['__release__'] ,
    packages = [v['__title__']] ,
    package_dir={v['__title__']: v['__title__']} ,
    package_data={
        'ecpet': ['default.conf', 'images/*'],
    },
    entry_points={
        'console_scripts': [
            'ecpet=ecpet:main',
        ],
    },
    author = v['__author__'] ,
    author_email = v['__author_email__'] ,
    license = v['__license__'] ,
    url = v['__url__'] ,
    install_requires=[
        'numpy',
        'scipy',
        'pandas',
        'netCDF4',
        'python-dateutil',
        'requests',
        'wxPython>=4.0',
        'matplotlib>=3.0',
        'Pypubsub',
        'pillow',
    ],
    description = v['__description__'],
    long_description=open('README.md').read(),
    long_description_content_type='text/markdown',

    test_suite='tests',
    keywords = ['eddy-covariance', 'data-analysis', 'atmospheric'],

    # Classification to help users understand installation options
    classifiers=[
        'Development Status :: 4 - Beta',
        'Environment :: Console',
        'Environment :: X11 Applications :: Qt',
        'Intended Audience :: Science/Research',
        'Operating System :: OS Independent',
        'Programming Language :: Python :: 3',
        'Programming Language :: Python :: 3.7',
        'Programming Language :: Python :: 3.8',
        'Programming Language :: Python :: 3.9',
        'Programming Language :: Python :: 3.10',
        'Programming Language :: Python :: 3.11',
        'Topic :: Scientific/Engineering :: Atmospheric Science',
    ],
)
