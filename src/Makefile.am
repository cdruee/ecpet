noinst_LIBRARIES = libecnan.a

libecnan_a_SOURCES = ec_nan.f90
libecnan_a_FFLAGS = -fno-range-check
libecnan_a_FCFLAGS = -fno-range-check

bin_PROGRAMS = ec_pre ec_post

ec_pre_SOURCES = slatec_routines.f90 \
                  ec_default.f90 ec_common.f90 ec_datetime.f90 \
                  ec_config.f90 \
                  ec_qcvm.f90 ec_qcext.f90  ec_pre.f90
ec_post_SOURCES = slatec_routines.f90 nswc_routines.f90 \
                  parcnst.f90 \
                  ec_default.f90 ec_common.f90 ec_datetime.f90 \
                  ec_config.f90 \
                  ec_ecpack.f90 ec_foot.f90 ec_post.f90

ec_pre_FFLAGS = -I/usr/include ${libnetcdf_CFLAGS}
ec_post_FFLAGS = -I/usr/include ${libnetcdf_CFLAGS}


ec_pre_LDADD = ${libnetcdf_LIBS} libecnan.a
ec_post_LDADD = ${libnetcdf_LIBS} libecnan.a

dist_doc_DATA=ec-frame.conf

ec_default.f90: ec_default.awk default.conf
	awk -f ec_default.awk  default.conf > ec_default.f90
