bin_SCRIPTS = ec-frame-run ec-frame-pre

dist_conf_DATA=default.conf

ec-frame-run: ec-frame-run.py
	cp -p ec-frame-run.py ec-frame-run

install-exec-hook:
	cd $(DESTDIR)$(bindir) && \
	  $(LN_S) ec-frame-run ec-pet
