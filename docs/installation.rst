Installation
============

Debian and Ubuntu
------------------

All Debian-based Linux distributions using APT (Advanced Packaging Tool); also including: Linux Mint, elementaryOS, bash on Windows and others.

EC-PeT is available from the repository at Universität Trier. For the time being you will need a password to access it.

To add the certificate of the repository to your keyring use::

    wget -qO - https://meteo.uni-trier.de/debian/keyFile | sudo apt-key add -

Then download the repository contents and install ec-pet::

    sudo apt-get update
    sudo apt-get install -y ec-pet

Available architectures:

* i386 (32-bit Intel)
* amd64 (64-bit Intel)
* armhf (ARM 32-bit hard-float)

Supported Distributions:

* Ubuntu 24.04 "**Noble** Numbat", LTS, i386 & amd64
* Ubuntu 22.04 "**Jammy** Jellyfish", LTS, i386 & amd64

..
  * Debian 8 "**jessie**", armhf only
  * Debian 9 "**stretch**", armhf only

..
    Windows
    -------

    Windows support via the `Anaconda Python Distribution <https://www.anaconda.com/what-is-anaconda/>`_ is planned as soon as wxPython 4.0 has become mature enough to allow seamless porting of the code to Python 3.

Python Package Installation
----------------------------

EC-PeT can be installed using pip::

    pip install ec-pet-<version>.tar.gz


..
  Or from source::

        git clone https://github.com/your-repo/ec-pet.git
        cd ec-pet
        pip install -e .

Requirements
~~~~~~~~~~~~

EC-PeT requires Python 3.7 or later and the following packages:

* numpy >= 1.18.0
* pandas >= 1.0.0
* scipy >= 1.4.0
* matplotlib >= 3.1.0
* wxPython >= 4.1.0 (for GUI)
* netCDF4 >= 1.5.0
* sqlite3 (included in Python standard library)

..
    Docker Installation
    -------------------

    EC-PeT is also available as a Docker container::

        docker pull ecpet/ec-pet:latest
        docker run -it --rm -v /path/to/data:/data ecpet/ec-pet

    This provides a consistent environment across different platforms and eliminates dependency issues.

Verification
------------

To verify your installation, run::

    ec-pet --version

This should display the version number and basic system information.

For a quick test of functionality::

    ec-pet --help

This will show the available command-line options and confirm that the installation is working correctly.
