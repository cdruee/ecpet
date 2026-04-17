#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Fri Aug  6 19:08:09 2021

@author: clemens
"""

from ecpet import ecconfig

a = ecconfig.Config()

v = a.get('RawDir')

print(v)

i = a.get('SonCal.QQType',kind='int')

print(i)
