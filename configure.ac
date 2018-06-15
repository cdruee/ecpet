#
# $Id$
#
define([release],esyscmd([sh -c "dpkg-parsechangelog --show-field Version| tr -d '\n'"]))
AC_INIT([ec-pet], [release], [druee@uni-trier.de])
AC_PREFIX_DEFAULT(.)
#
AC_CANONICAL_TARGET
#
#AC_PROG_LN_S
#
echo "=========== check for Python ==============="
#
AM_PATH_PYTHON([2.7])
#
# http://ac-archive.sourceforge.net/ac-archive/ac_python_module.html
#
AC_DEFUN([AC_PYTHON_MODULE],[
	AC_MSG_CHECKING(python module: $1)
	python -c "import $1" 2>/dev/null
	if test $? -eq 0;
	then
		AC_MSG_RESULT(yes)
		eval AS_TR_CPP(HAVE_PYMOD_$1)=yes
	else
		AC_MSG_RESULT(no)
		eval AS_TR_CPP(HAVE_PYMOD_$1)=no
		#
		if test -n "$2"
		then
			AC_MSG_ERROR(failed to find required module $1)
			exit 1
		fi
	fi
])
#
AC_PYTHON_MODULE([numpy])
AC_PYTHON_MODULE([pandas])
AC_PYTHON_MODULE([wx])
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
echo "=========== check for mkdocs ==============="
#
AC_CHECK_PROG(MKDOCS, mkdocs, mkdocs)
if test -z "$MKDOCS"; then
  AC_MSG_WARN([Unable to create HTML version of the user manual.])
fi
#
AM_CONDITIONAL([HAVE_MKDOCS], test -n "$MKDOCS")
#
#AM_COND_IF([HAVE_MKDOCS], [
#    AC_CONFIG_FILES([doc/html/mkdocs.yml])
#])
#
echo "=========== host= $host ==============="
#
AC_CONFIG_FILES([Makefile src/Makefile images/Makefile doc/Makefile])
AM_INIT_AUTOMAKE([foreign])
AC_OUTPUT
