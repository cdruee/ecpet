
all-local:
	$(PYTHON) setup.py build
	
install-exec-local:
	$(PYTHON) setup.py install \
	--prefix $(DESTDIR)$(prefix) \
	--single-version-externally-managed \
	--record $(DESTDIR)$(pkgpythondir)/install_files.txt \
	--verbose
	
	
uninstall-local:
	cat $(DESTDIR)$(pkgpythondir)/install_files.txt | xargs rm -rf
	rm -rf $(DESTDIR)$(pkgpythondir)

clean-local:
	rm -rf build
