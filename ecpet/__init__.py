#!/usr/bin/env python3
# -*- coding: utf-8 -*-
#
# Copyright (C) 2018-2021  Clemens Drüe, Universität Trier
#
'''
'''
from ._version import __title__, __release__


def main():
    from . import ecmain
    ecmain.user_interface()


if __name__ == '__main':
    main()
