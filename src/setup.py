#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Sat Jun 30 01:17:55 2018

@author: clemens
"""
# Combining GNU Autotools and Python setuptools 
# https://blog.kevin-brown.com/programming/2014/09/24/combining-autotools-and-setuptools.html


import os
from setuptools import setup

# Utility function to read the README file.
# Used for the long_description.  It's nice, because now 1) we have a top level
# README file and 2) it's easier to type in the README file than to put a raw
# string in below ...
def read(fname):
    return open(os.path.join(os.path.dirname(__file__), fname)).read()

setup(
    name = "ec_pet",
    version = "0.1.0",
    author = "Clemens Druee",
    author_email = "druee@uni-trier.de",
    description = ("Eddy-Covariance software."),
    license = "proprietary",
    keywords = "",
    url = "http://meteo.uni-trier.de/ec-pet",
    packages=['ecpet'],
    long_description=read('README'),
    classifiers=[
        "Development Status :: 3 - Alpha",
        "Topic :: Utilities",
        "License :: OSI Approved :: BSD License",
    ],
    scripts=['ec-pet'],
    data_files=[
        ('ec-pet', ['default.conf']),
    ]
)
