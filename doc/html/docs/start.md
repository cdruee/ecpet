# Using EC-PeT

## Graphical user interface

If you start EC-PeT by (double) clicking the appropriate symbol or whatever, depending on your installtion, the intial screen will come up:

![graphical user interface](img/gui_start.png)

As a first step create a new project:

* Click **File** >> **New Project**
* Select a folder, where you want to store the project file and a name for the project file. Then click **Save**   
Note that the project file will get rather large during processing, as a rule of thumb, it will reach a similar size as the raw data.
* Create a config by Clicking **Config** >> **Create**.
* The Create Wizard comes up and guides you adjusting the most important settings. Click **Next** on each page and **Finish** on the last.
* Write the config to your project file by selecting **Config** >> **Store** (this will actually create the project file).
* Click the **START** button, sit back and watch the progress bars finish.

## Command-line interface

Assuming ec-pet is in your path, you can start 
EC-PeT by the command `ec-pet`.

Incoking `ec-pet` without any argumnent brings up the graphical user interface. Just type 'ec-pet -h' to get a simple help:

```
usage: ec-pet [-h] [-v | -q] {gui,run,update,make} ...

EC-PeT -- elaboratio concursuum perturbationum Treverensis *)

positional arguments:
  {gui,run,update,make}
    gui                 start graphic user interface (GUI)
    run                 use existing configuration, create new project and run
                        it
    update              use existing configuration, alter it according to the
                        command-line options, create new project and run it
    make                generate a new default configuration file (including
                        the command-line options)

optional arguments:
  -h, --help            show this help message and exit
  -v                    increase output verbosity
  -q                    decrease output verbosity

*)= eddy-covariance software from Trier

```

To get similar help for the subcommands gui, run, update, and make type for example `ec-pet run -h`.

### Verbosity

The program normally tries to inform the user about the progress of the processing. To reduce the amount of output, use the `-q` option. Repeat up to four times to mute information, warnings, errors, or critical errors.
Use `-v` to get more detailed information; repeat for more. Be warned `-vvv' gives an insane amount of output)

