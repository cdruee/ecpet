Installation
============

Python Package Installation
----------------------------

EC-PeT can be installed from the Python Package Index site (``pypi.org``)
using pip::

    pip install ecpet

As an alternative, it can be instelled using a release tarball
(e.g. downloaded from gitlab)::

    pip install ecpet-<version>.tar.gz


..
  Or from source::

        git clone https://github.com/your-repo/ec-pet.git
        cd ec-pet
        pip install -e .

Debian and Ubuntu
------------------

All Debian-based Linux distributions using APT (Advanced Packaging Tool); also including: Linux Mint, elementaryOS, bash on Windows and others.

EC-PeT ``.deb`` is currently only available from the repository at
Universität Trier and you will need a password to access it from
outside the campus.

First, add the certificate of the repository to your keyring files::

    wget -qO - https://meteo.uni-trier.de/debian/keyFile | sudo tee /usr/share/keyrings/uwm-archive-keyring.gpg

Then add the the repository::

    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/uwm-archive-keyring.gpg] https://meteo.uni-trier.de/ubuntu/ noble main non-free contrib" | sudo tee /etc/apt/sources.list.d/uwm.list

Next, store the password (replace ++++++ with username and ****** with the actual password)::

    echo "machine meteo.uni-trier.de login ++++++ password ******" | tee -a /etc/apt/auth.conf

Finally download the repository contents and install ec-pet::

    sudo apt-get update
    sudo apt-get install -y ec-pet

Available architectures:

* amd64 (64-bit Intel)
* armhf (ARM 32-bit hard-float)

Supported Distributions (as of 07-2025):

* Ubuntu 24.04 "**Noble** Numbat", LTS, amd64
* Ubuntu 22.04 "**Jammy** Jellyfish", LTS, amd64

* Debian 12 "**bookworm**", armhf only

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
