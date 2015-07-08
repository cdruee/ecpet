#
# $Id$
#
define([svnversion], esyscmd([sh -c "svn info | awk '/Changed Rev/{print \$4}'|tr -d '\n'"]))dnl
define([release],esyscmd([sh -c "grep version= ec_common.f | sed -e s/.*=\'// -e s/\'.*// |tr -d '\n'"]))dnl
define([diststring],[$1[.]$2])dnl
AC_PREFIX_DEFAULT(.)
AC_INIT([ec-frame], diststring([release],[svnversion]), [druee@uni-trier.de])
AC_LANG([Fortran])
AM_INIT_AUTOMAKE([-Wall -Werror foreign])
# fix for automake 1.14+
#m4_pattern_allow([AM_PROG_AR])
AM_PROG_AR
#
AC_PROG_F77
AC_PROG_FC
AC_F77_LIBRARY_LDFLAGS
AC_FC_LIBRARY_LDFLAGS
AC_F77_DUMMY_MAIN
AC_FC_DUMMY_MAIN
AC_F77_MAIN
AC_FC_MAIN
AC_F77_WRAPPERS
AC_FC_WRAPPERS
AC_F77_FUNC
AC_FC_FUNC
## olny works autoconf > 2.69
#AC_F77_PP_SRCEXT(f)
#AC_FC_PP_SRCEXT(f90)
##
#
#FCFLAGS="$FCFLAGS -cpp -Wall -Wno-error=maybe-uninitialized -fbounds-check -fcheck=all"
#FCFLAGS="$FCFLAGS -cpp -Wall -fbounds-check -fcheck=all"
FCFLAGS="$FCFLAGS -cpp -Wall -fbounds-check"
FFLAGS="$FFLAGS -cpp -Wall -fbounds-check"
#
AC_PROG_RANLIB
FLIBS="$FLIBS -static"
FCLIBS="$FCLIBS -static"
PKG_CHECK_MODULES([libnetcdf], [netcdf])
echo "=========== host= $host ==============="
AS_CASE([$host],
  [i686-w64-mingw32],[libnetcdf_CFLAGS="-g -O2 -I/usr/i686-w64-mingw32/include -L/usr/i686-w64-mingw32/lib"],
  [libnetcdf_CFLAGS=$(pkg-config --variable=fflags netcdf)]
)
AS_CASE([$host],
  [i686-w64-mingw32],[libnetcdf_LIBS="-lnetcdf"],
  [libnetcdf_LIBS=$(pkg-config --variable=flibs netcdf)]
)
AC_SUBST([libnetcdf_CFLAGS])
AC_SUBST([libnetcdf_LIBS])
echo "=========== libnetcdf_CFLAGS= $libnetcdf_CFLAGS"
echo "=========== libnetcdf_LIBS= $libnetcdf_LIBS"
AC_CONFIG_FILES([
 Makefile
])
AC_OUTPUT
echo "FFLAGS="$FFLAGS
echo "FCFLAGS="$FCFLAGS
