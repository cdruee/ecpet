
all: ec_pre.x64 ec_post.x64

ec_pre.x64: ec_pre.f ec_common.o ec_nan.o ec_datetime.o ec_qcvm.o ec_qcext.o nr_quicksort.o
	gfortran -fbounds-check -g -O3 \
	         -I/usr/include \
	         -L/usr/lib -lnetcdff -lnetcdf \
	         ec_common.o ec_nan.o ec_datetime.o \
	         ec_qcvm.o ec_qcext.o nr_quicksort.o \
	         ec_pre.f -o ec_pre.x64

ec_post.x64: ec_post.f ec_common.o ec_nan.o ec_datetime.o ec_ecpack.o ec_foot.o miller.o
	gfortran -fbounds-check -g -O3 \
	         -I/usr/include \
	         -L/usr/lib -lnetcdff -lnetcdf \
	         ec_common.o ec_nan.o ec_datetime.o \
	         ec_ecpack.o ec_foot.o miller.o \
	         ec_post.f -o ec_post.x64

test: ec_foot_test.x64

ec_foot_test.x64: ec_foot_test.f ec_common.o ec_nan.o ec_datetime.o ec_ecpack.o miller.o
	gfortran -fbounds-check -g -O3 \
	         ec_common.o ec_nan.o ec_datetime.o \
	         ec_ecpack.o miller.o \
	         ec_foot_test.f -o ec_foot_test.x64

ec_nan.o: ec_nan.f
	gfortran -c -fbounds-check -g -fno-range-check $<

ec_qcext.o: ec_qcext.f nr_quicksort.o
	gfortran -c -fbounds-check -g  $<

ec_foot.o: ec_foot.f ec_common.o miller.o
	gfortran -c -fbounds-check -g  $<

%.o: %.f
	gfortran -c -fbounds-check -g $<

%.o: %.f90
	gfortran -c -fbounds-check -g $<

