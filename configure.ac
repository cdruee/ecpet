#
# $Id$
#
define([release],esyscmd([sh -c "grep -E 'release[ ]*=' src/ec_common.f90 | sed 's/.*'\''\(.*\)'\''.*/\1/'| tr -d '\n'"]))
AC_PREFIX_DEFAULT(.)
AC_INIT([ec-frame], [release], [druee@uni-trier.de])
AC_LANG([Fortran])
AC_CANONICAL_TARGET
AM_INIT_AUTOMAKE([-Wall -Wportability foreign])
# fix for automake 1.14+
#m4_pattern_allow([AM_PROG_AR])
AM_PROG_AR
#
AC_PROG_LN_S
#
echo "=========== check for LaTeX ==============="
#
AC_CHECK_PROG(PDFLATEX, pdflatex, pdflatex)
if test -z "$PDFLATEX"; then
  AC_MSG_WARN([Unable to create PDF version of the user manual.])
fi
AC_CHECK_PROG(BIBTEX, bibtex, bibtex)
if test -z "$BIBTEX"; then
  AC_MSG_WARN([Unable to create LaTeX bibliography.])
fi
#
AM_CONDITIONAL([HAVE_PDFLATEX], test -n "$PDFLATEX")
#
#
echo "=========== check for Python ==============="
#
AM_PATH_PYTHON([2.7])

echo "=========== setup F90+ compiler ==============="
## olny works autoconf > 2.69
#AC_F77_PP_SRCEXT(f)
#AC_FC_PP_SRCEXT(f90)
#
STACKSIZE=esyscmd([sh -c "ulimit -s| tr -d '\n'"])
FCFLAGS="-g -fmax-stack-var-size=$STACKSIZE"
echo "$FCFLAGS"
AC_LANG([Fortran])
AC_PROG_FC
AC_FC_FREEFORM
AC_FC_LIBRARY_LDFLAGS
AC_FC_DUMMY_MAIN
AC_FC_MAIN
AC_FC_WRAPPERS
AC_FC_FUNC
#AC_FC_CHECK_BOUNDS
AC_FC_MODULE_FLAG
AC_OPENMP
FCFLAGS="$FCFLAGS $OPENMP_FCFLAGS"
FCFLAGS="$FCFLAGS -Wall -fbounds-check $FC_MODINC/usr/include"
FCLIBS="$FCLIBS -static"

echo "==> FCLIBS= $FCLIBS"
echo "==> FCFLAGS= $FCFLAGS"

echo "=========== test prerequisites ==============="
echo "=========== host= $host ==============="


libnetcdf_CFLAGS=$(pkg-config --variable=fflags netcdf)
libnetcdf_LIBS=$(pkg-config --variable=flibs netcdf)
AC_SUBST([libnetcdf_CFLAGS])
AC_SUBST([libnetcdf_LIBS])

AC_PROG_RANLIB
PKG_CHECK_MODULES([libnetcdf], [netcdf])
libnetcdf_CFLAGS="$libnetcdf_CFLAGS -L/usr/lib/$target_cpu-$target_os"
libnetcdf_LIBS="$libnetcdf_LIBS  -lnetcdff"

echo "==> libnetcdf_CFLAGS= $libnetcdf_CFLAGS"
echo "==> libnetcdf_LIBS= $libnetcdf_LIBS"

echo "=========== finish ==============="
AC_CONFIG_FILES([Makefile src/Makefile images/Makefile doc/Makefile])
AC_OUTPUT
