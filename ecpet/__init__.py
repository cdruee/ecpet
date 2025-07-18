#!/usr/bin/env python3
# -*- coding: utf-8 -*-
#
# Copyright (C) 2018-2021  Clemens Drüe, Universität Trier
#
'''
'''
from ._version import __title__, __description__, __release__
from ._version import __url__, __author__, __author_email__
from ._version import __license__, __copyright__


def main():
    from . import ecmain
    ecmain.user_interface()


if __name__ == '__main':
    main()
