noinst_LIBRARIES = libecnan.a

libecnan_a_SOURCES = ec_nan.f
libecnan_a_FFLAGS = -fno-range-check
libecnan_a_FCFLAGS = -fno-range-check

bin_PROGRAMS = ec_pre ec_post

ec_pre_SOURCES = slatec_routines.f \
                  ec_common.f ec_datetime.f \
                  ec_qcvm.f ec_qcext.f  ec_pre.f
ec_post_SOURCES = slatec_routines.f nswc_routines.f90 \
                  parcnst-2.5.20.inc \
                  ec_common.f ec_datetime.f \
                  ec_ecpack.f ec_foot.f ec_post.f

ec_pre_FFLAGS = -I/usr/include ${libnetcdf_CFLAGS}
ec_post_FFLAGS = -I/usr/include ${libnetcdf_CFLAGS}


ec_pre_LDADD = ${libnetcdf_LIBS} libecnan.a
ec_post_LDADD = ${libnetcdf_LIBS} libecnan.a


