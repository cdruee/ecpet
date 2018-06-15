bin_PROGRAMS=ec-pet
ec_pet_SOURCES=ec-pet.in

dist_run_DATA=default.conf

dist_run_SCRIPTS=*.py

rundir=${datarootdir}/${PACKAGE}


ec-pet$(EXEEXT): ec-pet.in
	sed -e 's,[@]pythondir[@],$(pythondir),g' $< > $@

