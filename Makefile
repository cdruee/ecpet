SHELL='/bin/bash'

all: ec_pre.x64 ec_post.x64

windows:
	if [ ! -d win ]; then mkdir win; fi; \
  cp Makefile.win win/Makefile; \
  pushd win; \
  make; \
  popd

ec_pre.x64: ec_pre.f ec_common.o ec_nan.o ec_datetime.o ec_qcvm.o ec_qcext.o slatec_routines.o
	gfortran -fbounds-check -g -O3 \
	         -I/usr/include \
	         -L/usr/lib -lnetcdff -lnetcdf \
	         ec_common.o ec_nan.o ec_datetime.o \
	         ec_qcvm.o ec_qcext.o slatec_routines.o \
	         ec_pre.f -o ec_pre.x64

ec_post.x64: ec_post.f ec_common.o ec_nan.o ec_datetime.o ec_ecpack.o ec_foot.o nswc_routines.o
	gfortran -fbounds-check -g -O3 \
	         -I/usr/include \
	         -L/usr/lib -lnetcdff -lnetcdf \
	         ec_common.o ec_nan.o ec_datetime.o \
	         ec_ecpack.o ec_foot.o nswc_routines.o \
	         ec_post.f -o ec_post.x64

ec_nan.o: ec_nan.f
	gfortran -c -fbounds-check -g -fno-range-check $<

ec_qcext.o: ec_qcext.f slatec_routines.o
	gfortran -c -fbounds-check -g  $<

ec_foot.o: ec_foot.f ec_common.o nswc_routines.o
	gfortran -c -fbounds-check -g  $<

%.o: %.f
	gfortran -c -fbounds-check -g $<

%.o: %.f90
	gfortran -c -fbounds-check -g $<

