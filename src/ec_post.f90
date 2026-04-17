!**********************************************************************
!
PROGRAM ec_post
!
! Code converted using TO_F90 by Alan Miller
! Date: 2016-03-22  Time: 17:18:32
!
!**********************************************************************

! TODO List

!      comment declarations
!        Quantifizierung systematischer Fehler  (Energiebilanz,abschnittsweise in Abhängigkeit von Ernte, Blattfall etc., mindestens monatl
!        Spike-Detektion für Flüsse: Tag/Nacht getrennt, 14-tägige Fenster (13 Tage Überlappung), Outlyer-Test, BoxCox-Test, wie Tino Ra

use ec_common
use ec_default
use ec_nan
use ec_datetime
use ec_ecpack, rhoco2 => co2

IMPLICIT NONE

INTEGER, PARAMETER ::  mxrec=52704  !6*24*366
INTEGER, PARAMETER ::  mxp=128
INTEGER, PARAMETER ::  mxsrc=32
INTEGER, PARAMETER ::  noutval=24


INTEGER :: i,j,k ,del(nflx)  &
    ,flag1(nval,ntst,mxrec) ,flag2(nval,npts,mxrec)  &
    ,flag(nflx,mxrec) ,flagtmp(nflx)  &
    ,flgtime(2,3,mxrec) ,flxtime(2,3,mxrec)  &
    ,fverb ,iarg ,iconf  &
    ,idir(2) ,iflx,ipts,iq2,ival  &
    ,IOSTAT ,iotmp  &
    ,it,iv,inttime(2,3,mxrec)  &
    ,kill ,nex  &
    ,narg &
    ,ni,nf,nd ,np(mxsrc)  &
    ,nsrc ,tfn,tfval(nval*(ntst+npts))
INTEGER  :: cfgfid,flgfid,intfid,qccfid
REAL  :: dd(mxrec) ,ff(mxrec)  &
    ,tau(mxrec) ,tau_err(mxrec)  &
    ,h0(mxrec) ,h0_err(mxrec)  &
    ,e0(mxrec) ,e0_err(mxrec)  &
    ,c0(mxrec) ,c0_err(mxrec)  &
    ,cn(mxrec) ,cn_err(mxrec)  &
    ,u_st(mxrec) ,u_st_err(mxrec)  &
    ,cco2(mxrec) ,cco2_err(mxrec)  &
    ,molco2(mxrec) ,molco2_err(mxrec)  &
    ,l_st(mxrec) ,pp(mxrec)  &
    ,q(mxrec) ,rho(mxrec)  &
    ,sigma(nval,mxrec) ,tl(mxrec)  &
    ,theta(mxrec) ,theta_v(mxrec)  &
    ,wmean(mxrec)
REAL  :: a_theta ,c0_errthr,cerrmin,cerrfac  &
    ,d_0 ,ditc  &
    ,e0_errthr,eerrmin,eerrfac ,ex(2,mxp)  &
    ,f ,h0_errthr,herrmin,herrfac  &
    ,in(mxsrc,mxrec) ,itcm,itcc  &
    ,itclim1,itclim2,itchmin ,lat,lon  &
    ,minfoot ,outval(noutval)  &
    ,qm2(nq2,mxrec) ,q_st  &
    ,t_st ,tauerr  &
    ,tauerrthr,terrmin,terrfac ,wlimit1,wlimit2  &
    ,z_m ,xp(mxsrc,mxp),yp(mxsrc,mxp)  &
    ,xtmp,ytmp
LOGICAL ::disable(npts) ,terr

CHARACTER (LEN=10):: valtmp(2)
CHARACTER (LEN=7):: flgname(nval,ntst),tfnam(nval*(ntst+npts))
CHARACTER (LEN=22):: cverb
CHARACTER (LEN=32):: token
CHARACTER (LEN=256):: FMT
CHARACTER (LEN=512):: qcconf,mainconf
CHARACTER (LEN=512):: string
CHARACTER (LEN=512):: ff1name,intname,flxname,polname,poltmp
CHARACTER (LEN=512):: outname,ff2name,sonname,filnam
CHARACTER (LEN=512):: opath,ppath
CHARACTER (LEN=1024):: srcstr,tmpstr
CHARACTER (LEN=2048):: line
CHARACTER (LEN=2048):: frules(nflx),irules
CHARACTER (LEN=2048):: frutmp(nflx),irutmp

! say hello
CALL log_info('')
CALL log_info('EC_POST: EC-Pack postprocessing, Version '//version)
CALL log_info('(c) 2010-2017 Clemens Druee, Umweltmeteorologie, Uni Trier')
CALL log_info('')

! default settings

CALL buf2conf(defaultconf,ndefault,defaulttok,defaultstor)

opath='tmp'
ppath='ec-flux-conf'
intname='inter-ec.dat'
ff1name='flags1-ec.dat'
ff2name='flags2-ec.dat'
flxname='ec-flux.dat'
qcconf='-'
sonname='-'
outname='qced-flux.dat'
polname='area.dat'
lat=nan
lon=nan
d_0=0.
disable=.false.
frules=""
irules=""
nsrc=0
nex=0
kill=2

! comand line arguments
narg=iargc()
IF (narg == 0) THEN
  ! read main config from stdin
  mainconf='-'
ELSE
  mainconf=''
  ! read command line options
  iarg=1
  DO WHILE (iarg .LE. narg)
    CALL getarg(iarg,line)
    CALL log_debug(istr(narg)//' '//istr(iarg)//' '//trim(line))
    ! is agrument a switch?
    IF (line(1:1) == '-') THEN
      ! get help
      IF (INDEX(line,'h') .GT. 0) THEN
        CALL usage
      END IF
      ! set verbosity
      IF (INDEX(line,'v') .GT. 0) THEN
        iarg=iarg+1
        CALL getarg(iarg,cverb)
        READ(cverb,*,IOSTAT=IOSTAT) verb
        CALL log_debug('set logging level to '//istr(verb))
      END IF
    ELSE
      IF (mainconf == '') THEN
        CALL getarg(iarg,mainconf)
        CALL log_debug('read main configuration from'//trim(mainconf))
      ELSE
        CALL log_error('multiple configuration files given')
        STOP
      ENDIF
    END IF
    iarg=iarg+1
  END DO
END IF
!     look at the clock
CALL log_verbose('started at '//ctime(INT(time8())))

! read ec-pack main config file

IF (mainconf == '') THEN
  CALL log_critical('no configuration file given')
  STOP
ELSE IF (mainconf == '-') THEN
  CALL log_verbose('read main configuration from stdin')
  ! File name "-" means read stdin
  cfgfid=5
ELSE
  CALL log_info('read main configuration file')
  ! open File
  CALL get_lun(cfgfid)
  OPEN (cfgfid,file=trim(mainconf),status='old')
ENDIF
CALL file2buf(cfgfid,confbuf)
IF (cfgfid.NE.5) THEN
  ! close File
  CLOSE (cfgfid)
ENDIF
CALL log_debug('read '//str(len_trim(confbuf))//' bytes into buffer')
CALL buf2conf(confbuf,nconf,conftok,confstor) ! => nconf,conftok,confstor
CALL mergeconf(nconf,conftok,confstor,ndefault,defaulttok,defaultstor)
CALL log_verbose('... done')


DO iconf = 1,nconf
! interpret data
  token=upcase(trim(conftok(iconf)))
  string=getconf(token,nconf,conftok,confstor)
! paths
  IF (trim(token) == upcase('OutDir')) THEN
    opath=unquote(string)
    IF (opath(len_trim(opath):len_trim(opath)) == '/') THEN
      opath=opath(1:len_trim(opath)-1)
    END IF
    CALL log_verbose('output path        :'//trim(opath))
  ELSE IF (trim(token) == upcase('FluxName')) THEN
    flxname=unquote(string)
    CALL log_verbose('ec-flux data file  :'//trim(flxname))
  ELSE IF (trim(token) == upcase('Parmdir')) THEN
    ppath=unquote(string)
    IF (ppath(len_trim(ppath):len_trim(ppath)) == '/') THEN
      ppath=ppath(1:len_trim(ppath)-1)
    END IF
    CALL log_verbose('param. path        :'//trim(ppath))
  ELSE IF (trim(token) == upcase('SonName')) THEN
    sonname=unquote(string)
    CALL log_verbose('sonic calibration  :'//trim(sonname))
  ELSE IF (trim(token) == upcase('InterName')) THEN
    intname=unquote(string)
    CALL log_verbose('interval file      :'//trim(intname))
! extensions
  ELSE IF (trim(token) == upcase('QCConf')) THEN
    qcconf=unquote(string)
    CALL log_verbose('qc config file     :'//trim(qcconf))
  ELSE IF (trim(token) == upcase('QCOutName')) THEN
    outname=unquote(string)
    CALL log_verbose('qc flux output file:'//trim(outname))
  ELSE IF (trim(token) == upcase('FlagsNamePre')) THEN
    ff1name=unquote(string)
    CALL log_verbose('preproc. flags file:'//trim(ff1name))
  ELSE IF (trim(token) == upcase('FlagsNamePost')) THEN
    ff2name=unquote(string)
    CALL log_verbose('postpr. flags file :'//trim(ff2name))
  ELSE IF (trim(token) == upcase('QCdisable')) THEN
    DO i=1,npts
      IF (INDEX(trim(string),pts(i)) > 0) THEN
        disable(i)=.true.
        CALL log_verbose('disabled post test '//pts(i))
      END IF
    END DO
  ELSE IF (trim(token) == upcase('SourceArea')) THEN
    polname=unquote(string)
    CALL log_verbose('source area polygon file  :'//trim(polname))
  ELSE IF (trim(token) == upcase('ExcludeSector')) THEN
    line=unquote(string)
    IF (len_trim(line) > 0) THEN
      i=0
      line=ADJUSTL(line)
      DO WHILE (LEN_TRIM(line) > 0)
        i=i+1
        READ(line,*) ex(2-mod(i,2),1+int((i-1)/2))
        CALL log_debug(str(2-mod(i,2))//' '//str(1+int((i-1)/2))// &
                       ' -> '//str(ex(2-mod(i,2),1+int((i-1)/2))))
        line=line(index(line,' '):)
        line=ADJUSTL(line)
        IF (i>2*mxp) THEN
          CALL log_critical('too many excluded sector boundaries')
          STOP
        END IF
      END DO
      nex=i/2
      IF (mod(i,2)==1) THEN
        CALL log_critical('odd number of excluded sector boundaries')
        STOP
      END IF
      IF (ex(1,nex) >= ex(2,nex)) THEN
        CALL log_critical('excluded sector start >= end value')
        STOP
      END IF
      IF ( nex > 0 ) THEN
        DO i = 1,nex
          WRITE (tmpstr,*) 'excluded sector #',i  &
                ,'(',ex(1,i),'--',ex(2,i),')'
          CALL log_verbose(tmpstr)
        END DO
      END IF
    ELSE
      CALL log_verbose('excluded sector: none')
    ENDIF
  ELSE IF (trim(token) == upcase('InstLatLon')) THEN
    line=unquote(string)
    DO WHILE (INDEX(line,",") > 0)
      line(INDEX(line,","):INDEX(line,","))=" "
    END DO
    READ (line,*) lat,lon
    write (tmpstr,*) 'instrument position lat: ',lat,'°',  &
        ' lon: ',lon,'°'
    CALL log_verbose(tmpstr)
  ELSE IF (trim(token) == upcase('Displacement')) THEN
    line=unquote(string)
    READ (line,*) d_0
    write (tmpstr,*) 'diplacement height  :',d_0,'m'
    CALL log_verbose(tmpstr)
  ELSE IF (token(1:5) == upcase('Flag_')) THEN
    line=unquote(string)
    iflx=-1
    DO i=1,nflx
!             write (*,*)flx(i),index(trim(line),flx(i))
      IF (INDEX(token,flx(i)) == 1) THEN
        iflx=i
      END IF
    END DO
    IF (iflx > 0) THEN
      frules(iflx)=adjustl(line(4:))
      CALL log_verbose('FlagRules for '//flx(iflx)//':'//frules(iflx))
    ELSE
      CALL log_error('no flux in flagrule:'//line)
    END IF
  ELSE IF (trim(token) == upcase('InterRules')) THEN
    irules=unquote(string)
    CALL log_verbose('InterRules:'//trim(irules))
  END IF
END DO

! adjust paths

IF (len_trim(ppath) == 0) ppath='.'
IF (len_trim(opath) == 0) opath='.'
IF (direxist(opath,.true.)) THEN
  CALL log_verbose('output directory present: '//trim(opath))
END IF

! get anemometer heigth from configuartion file

CALL getcalconfig(sonname,ppath,nconf,conftok,confstor,sonprefix,'QQZ',z_m)
WRITE (tmpstr,*) 'anemometer height is ',z_m,'m'
CALL log_verbose(tmpstr)

! quality check configuartion

CALL postconfig(trim(qcconf),trim(ppath),qc_prefix)

! do some checks if confugration is consistent

IF (.NOT.disable(itc)) THEN
  IF (isnan(lat).OR.ABS(lat) > 90.) THEN
    WRITE(tmpstr,'(a,x,f7.3)')'       lat =',lat
    CALL log_error(tmpstr)
    CALL log_critical('itc test activated but latitude is invalid')
    STOP
  END IF
END IF

! read data

! interval file

filnam=trim(ppath)//'/'//trim(intname)
CALL log_info('read interval file:'//trim(filnam))
CALL get_lun(intfid)
OPEN(intfid,FILE=trim(filnam),STATUS="old")
READ (intfid,'(a)',IOSTAT=IOSTAT) line
IF (INDEX(line,'ncfile') /= 0.AND.IOSTAT == 0) THEN
  ni=0
  DO WHILE (IOSTAT == 0)
    READ (intfid,'(a)',IOSTAT=IOSTAT) line
    IF (IOSTAT == 0) THEN
      ni=ni+1
      CALL log_insane(trim(line))
      READ (line, '(2(i3.3,x,i2.2,x,i2.2,x)'//  &
          ',a10,x,a8,x,a,x,a)') &
!     &         ',f10.8,x,f8.2,x,a,x,a)')  &
      (inttime(1,i,ni),i=1,3), (inttime(2,i,ni),i=1,3),  &
          (valtmp(i),i=1,2)
! try reading
      READ(valtmp(2),*,IOSTAT=i) pp(ni) ! in Pa
! set to nan value, if read failed
      IF (i /= 0.OR.isnan(pp(ni))) THEN
        IF (ni > 1) THEN
          IF (.NOT.isnan(pp(ni-1))) THEN
            pp(ni)=pp(ni-1)
          ELSE
            pp(ni)=nan
          END IF
        ELSE
          pp(ni)=pnull
        END IF
      END IF
    END IF
  END DO
  WRITE (tmpstr,*) 'read ',ni,' intervals from '//trim(filnam)
  CALL log_verbose(tmpstr)
ELSE
  CALL log_critical('interval file missing or corrupt:'//trim(filnam))
  STOP
END IF
CLOSE(intfid)

! flags file

filnam=trim(opath)//'/'//trim(ff1name)
CALL log_info('read flags file:'//trim(filnam))
CALL get_lun(flgfid)
OPEN(flgfid,FILE=trim(filnam),STATUS="old")
READ (flgfid,'(a)',IOSTAT=IOSTAT) line
IF (INDEX(line,'ux__spk') /= 0.AND.IOSTAT == 0) THEN
! throw away time column names
  line=adjustl(line)
  DO i=1,6
    WRITE (tmpstr,*) "ignoring cloumn '"//line(1:INDEX(line," ")-1)//"'"
    CALL log_debug(tmpstr)
    line=line(INDEX(line," ")+1:len_trim(line))
  END DO
! read flag names
  DO it=1,ntst
    DO iv=1,nval
      flgname(iv,it)=line(1:INDEX(line," ")-1)
      line=line(INDEX(line," ")+1:len_trim(line))
      WRITE (tmpstr,*)"val",iv,"tst",it,"name '"//flgname(iv,it)//"'"
      CALL log_debug(tmpstr)
      IF (flgname(iv,it) /= val(iv)//'_'//tst(it)) THEN
        WRITE (tmpstr,*) 'expected ', 'flag ',val(iv)//'_'//tst(it),  &
            ', got ',flgname(iv,it)
        CALL log_critical(tmpstr)
        STOP
      END IF
    END DO
  END DO
! read flag values
  WRITE (FMT,'(a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
      ,nval*ntst,'(x,i1),' ,nval*nq2,'(x,g11.4))'
  IOSTAT=0
  nf=0
  DO WHILE (IOSTAT == 0)
    READ (flgfid,'(a)',IOSTAT=IOSTAT) line
    IF (IOSTAT == 0) THEN
      nf=nf+1
      READ (line,trim(FMT)) (flgtime(1,i,nf),i=1,3),  &
          (flgtime(2,i,nf),i=1,3), ((flag1(iv,it,nf),iv=1,nval),it=1,ntst)
    END IF
  END DO
  WRITE (tmpstr,*) 'read ',nf,' flags from '//trim(filnam)
  CALL log_verbose(tmpstr)
ELSE
  CALL log_critical('flags file missing or corrupt:'//trim(filnam))
  STOP
END IF
CLOSE(flgfid)

! flux data file

filnam=trim(opath)//'/'//trim(flxname)
CALL log_info('read flux data file:'//trim(filnam))
OPEN(flxfid,FILE=trim(filnam),STATUS="old")
READ (flxfid,'(a)',IOSTAT=IOSTAT) line
IF (INDEX(line,'EC_NCDF') == 0) THEN
  CALL log_critical('flux data file is corrupt:'//trim(filnam))
  STOP
END IF
READ (flxfid,'(a)',IOSTAT=IOSTAT) line
! old format          dMeanW           #CO2
IF (INDEX(line,'dMeanW           #CO2') /= 0 .AND.IOSTAT == 0) THEN
  CALL log_verbose('old flux data format recognized')
  nd=0
  READ (flxfid,*)
  DO WHILE (IOSTAT == 0)
    FMT='(2(I3,1X,2(I2,1X)),9(I6,1X),2(I5,1X),'// '29(2(G15.5:,1X)),'//  &
        'I13,  1X,'// '7(2(G15.5:,1X)), 4(I15,1X), 12(G15.5:,1X))'
    READ(flxfid,'(a)',IOSTAT=IOSTAT) line
    IF (IOSTAT == 0) THEN
      nd=nd+1
! change strange error codes to "NAN"
      DO WHILE (INDEX(line,'-1.#IND0') > 0)
        i=INDEX(line,'-1.#IND0')
        WRITE (line(i:i+7),'(a8)') '     NaN'
      END DO
      DO WHILE (INDEX(line,' 1.#QNAN') > 0)
        i=INDEX(line,' 1.#QNAN')
        WRITE (line(i:i+7),'(a8)') '     NaN'
      END DO
! change "NAN" to NAN value
      DO WHILE (INDEX(line,'            NaN') > 0)
        i=INDEX(line,'            NaN')
        WRITE (line(i:i+14),'(g15.5)') dummy
      END DO
      READ(line,FMT) (flxtime(1,i,nd),i=1,3),  &
          (flxtime(2,i,nd),i=1,3), m,(mok(i),i=1,7), mok(ttime),  &
          (idir(i),i=1,2), phys(qpvectwind), dphys(qpvectwind),  &
          mean(tsonic),dmean(tsonic), mean(tcouple),dmean(tcouple),  &
          mean(spechum),dmean(spechum), std(tsonic), dstd(tsonic),  &
          std(tcouple), dstd(tcouple), std(spechum), dstd(spechum),  &
          std(u), dstd(u), std(v), dstd(v),  &
          std(w), dstd(w), cov(tsonic,spechum),dcov(tsonic,spechum),  &
          cov(tcouple,spechum),dcov(tcouple,spechum),  &
          cov(tsonic,u),dcov(tsonic,u), cov(tcouple,u),dcov(tcouple,u),  &
          cov(spechum,u),dcov(spechum,u), phys(qphsonic),dphys(qphsonic),  &
          phys(qphtc),dphys(qphtc), phys(qplve),dphys(qplve),  &
          phys(qplvewebb),dphys(qplvewebb), phys(qpsumlve), dphys(qpsumlve),  &
          phys(qpustar),dphys(qpustar), phys(qptau),dphys(qptau),  &
          r,dr, struct(tsonic,tsonic), dstruct(tsonic,tsonic),  &
          struct(tcouple,tcouple), dstruct(tcouple,tcouple),  &
          struct(spechum,spechum), dstruct(spechum,spechum),  &
          struct(tsonic,spechum), dstruct(tsonic,spechum),  &
          struct(tcouple,spechum), dstruct(tcouple,spechum),  &
          phys(qpmeanw),dphys(qpmeanw), mok(rhoco2),  &
          mean(rhoco2), dmean(rhoco2), mean(specco2), dmean(specco2),  &
          std(rhoco2), dstd(rhoco2), std(specco2), dstd(specco2),  &
          phys(qpfco2),dphys(qpfco2), phys(qpfco2webb),dphys(qpfco2webb),  &
          phys(qpsumfco2), dphys(qpsumfco2),  &
          diagflag(qddelta), diagflag(qdlock),  &
          diagflag(qdhigh), diagflag(qdlow), (mean(i), i=1,3),  &
          ((cov(i,j),i=1,3),j=1,3)
      phys(qpdirfrom)=FLOAT(idir(1))
      dphys(qpdirfrom)=FLOAT(idir(2))
! dereference variables
      IF (phys(qpdirfrom) /= dummy) THEN
        dd(nd)=REAL(phys(qpdirfrom))
      ELSE
        dd(nd)=nan
      END IF
      IF (mean(u) /= dummy) THEN
        ff(nd)=REAL(mean(u))
      ELSE
        ff(nd)=nan
      END IF
      IF (phys(qptau) /= dummy) THEN
        tau(nd)=REAL(phys(qptau))
      ELSE
        tau(nd)=nan
      END IF
      IF (phys(qphsonic) /= dummy) THEN
        h0(nd)=REAL(phys(qphsonic))
      ELSE
        h0(nd)=nan
      END IF
      IF (phys(qpsumlve) /= dummy) THEN
        e0(nd)=REAL(phys(qpsumlve))
      ELSE
        e0(nd)=nan
      END IF
      IF (phys(qpsumfco2) /= dummy) THEN
        c0(nd)=REAL(phys(qpsumfco2))
      ELSE
        c0(nd)=nan
      END IF
      IF (dphys(qptau) /= dummy) THEN
        tau_err(nd)=REAL(dphys(qptau))
      ELSE
        tau_err(nd)=nan
      END IF
      IF (dphys(qphsonic) /= dummy) THEN
        h0_err(nd)=REAL(dphys(qphsonic))
      ELSE
        h0_err(nd)=nan
      END IF
      IF (dphys(qpsumlve) /= dummy) THEN
        e0_err(nd)=REAL(dphys(qpsumlve))
      ELSE
        e0_err(nd)=nan
      END IF
      IF (dphys(qpsumfco2) /= dummy) THEN
        c0_err(nd)=REAL(dphys(qpsumfco2))
      ELSE
        c0_err(nd)=nan
      END IF
      IF (phys(qpustar) /= dummy) THEN
        u_st(nd)=REAL(phys(qpustar))
      ELSE
        u_st(nd)=nan
      END IF
      IF (dphys(qpustar) /= dummy) THEN
        u_st_err(nd)=REAL(dphys(qpustar))
      ELSE
        u_st_err(nd)=nan
      END IF
      IF (std(u) /= dummy) THEN
        sigma(ux,nd)=REAL(std(u))
      ELSE
        sigma(ux,nd)=nan
      END IF
      IF (std(v) /= dummy) THEN
        sigma(uy,nd)=REAL(std(v))
      ELSE
        sigma(uy,nd)=nan
      END IF
      IF (std(w) /= dummy) THEN
        sigma(uz,nd)=REAL(std(w))
      ELSE
        sigma(uz,nd)=nan
      END IF
      IF (std(specco2) /= dummy) THEN
        sigma(co2,nd)=REAL(std(specco2))
      ELSE
        sigma(co2,nd)=nan
      END IF
      IF (std(spechum) /= dummy) THEN
        sigma(h2o,nd)=REAL(std(spechum))
      ELSE
        sigma(h2o,nd)=nan
      END IF
      IF (std(tsonic) /= dummy) THEN
        sigma(ts,nd)=REAL(std(tsonic))
      ELSE
        sigma(ts,nd)=nan
      END IF
      IF (mean(tsonic) /= dummy) THEN
        tl(nd)=REAL(mean(tsonic))
      ELSE
        tl(nd)=nan
      END IF
      IF (mean(spechum) /= dummy) THEN
        q(nd)=REAL(mean(spechum))
      ELSE
        q(nd)=nan
      END IF
      IF (mean(rhoco2) /= dummy) THEN
        cco2(nd)=REAL(mean(rhoco2))
      ELSE
        cco2(nd)=nan
      END IF
      IF (dmean(rhoco2) /= dummy) THEN
        cco2_err(nd)=REAL(dmean(rhoco2))
      ELSE
        cco2_err(nd)=nan
      END IF
      IF (mean(w) /= dummy) THEN
        wmean(nd)=REAL(mean(w))
      ELSE
        wmean(nd)=nan
      END IF
! void values if there are zero input data
! because ECPACK spits out zero as mean value instead of DUMMY
!              write (*,*)"H0(nd)=",H0(nd)
!           #u = 0 / #v = 0
      IF (mok(u) == 0.OR.mok(v) == 0) THEN
!               write (*,*) "(Mok(U).eq.0.or.Mok(V).eq.0)"
        dd(nd)=nan
        ff(nd)=nan
        tau(nd)=nan
        tau_err(nd)=nan
        u_st(nd)=nan
        u_st_err(nd)=nan
        sigma(ux,nd)=nan
        sigma(uy,nd)=nan
      END IF
!           #w = 0
      IF (mok(w) == 0) THEN
!               write (*,*)"(Mok(W).eq.0)"
        tau(nd) = nan
        h0(nd) = nan
        e0(nd) = nan
        c0(nd) = nan
        tau_err(nd) = nan
        h0_err(nd) = nan
        e0_err(nd) = nan
        c0_err(nd) = nan
        u_st(nd) = nan
        u_st_err(nd) = nan
        sigma(uz,nd) = nan
        wmean(nd) = nan
      END IF
!           #Tson = 0
      IF (mok(tsonic) == 0) THEN
!               write (*,*)"(Mok(TSonic).eq.0)"
        h0(nd) = nan
        h0_err(nd) = nan
        sigma(ts,nd) = nan
        tl(nd) = nan
      END IF
!           #RhoV = 0 / #q = 0
      IF (mok(humidity) == 0.OR.mok(spechum) == 0) THEN
!               write (*,*)"(Mok(Humidity).eq.0.or.Mok(SpecHum).eq.0)"
        e0(nd) = nan
        e0_err(nd) = nan
        sigma(h2o,nd) = nan
        q(nd) = nan
      END IF
!           #w = 0
      IF (mok(rhoco2) == 0) THEN
!               write (*,*)"(Mok(rhoco2).eq.0)"
        c0(nd) = nan
        c0_err(nd) = nan
        sigma(co2,nd) = nan
        cco2(nd) = nan
        cco2_err(nd) = nan
      END IF
!              write (*,*)"H0(nd)=",H0(nd)
! c           #w = 0
!             if (Mok(1).eq.0.or.Mok(2).eq.0) then
!               dd(nd) = nan
!               ff(nd) = nan
!               tau(nd) = nan
!               H0(nd) = nan
!               E0(nd) = nan
!               C0(nd) = nan
!               tau_err(nd) = nan
!               H0_err(nd) = nan
!               E0_err(nd) = nan
!               C0_err(nd) = nan
!               u_st(nd) = nan
!               u_st_err(nd) = nan
!               sigma(ux,nd) = nan
!               sigma(uy,nd) = nan
!               sigma(uz,nd) = nan
!               sigma(co2,nd) = nan
!               sigma(h2o,nd) = nan
!               sigma(ts,nd) = nan
!               Tl(nd) = nan
!               q(nd) = nan
!               cco2(nd) = nan
!               cco2_err(nd) = nan
!               wmean(nd) = nan
!             endif
! derived variables
      IF (notnan(tl(nd)).AND.notnan(pp(nd))) THEN
        theta(nd)=tl(nd)*(pnull/pp(nd))**(r_l/cp)
      ELSE
        theta(nd) = nan
      END IF
!              write (*,*)"Theta(nd) = ",Theta(nd)
      IF (notnan(tau(nd)).AND. notnan(u_st(nd)).AND.u_st(nd) /= 0.) THEN
        rho(nd)=tau(nd)/(u_st(nd)**2)
      ELSE
        rho(nd) = nan
      END IF
!              write (*,*)"rho(nd) = ",rho(nd)
      IF (notnan(theta(nd)).AND.notnan(q(nd))) THEN
        theta_v(nd)=theta(nd)*(1.+0.61*q(nd))
      ELSE
        theta_v(nd) = nan
      END IF
!              write (*,*)"Theta_v(nd) = ",Theta_v(nd)
      IF (notnan(theta(nd))) THEN
        a_theta=0.61*cp*theta(nd)/l_v
      ELSE
        a_theta = nan
      END IF
!              write (*,*)"a_theta = ",a_theta
      IF (notnan(u_st(nd)).AND. notnan(theta_v(nd)).AND.  &
            notnan(h0(nd)).AND. notnan(a_theta).AND.  &
            notnan(e0(nd)).AND. notnan(rho(nd))) THEN
!              write (*,*)"L_st feucht",Theta_v(nd),notnan(Theta_v(nd))
        l_st(nd)=-(u_st(nd)**3*theta_v(nd))/  &
            (kappa*g*(h0(nd)+a_theta*e0(nd))/(rho(nd)*cp))
      ELSE IF (notnan(u_st(nd)).AND.&
        notnan(theta(nd)).AND. notnan(h0(nd)).AND.  &
            notnan(rho(nd))) THEN
! calculate Obukhov lenght for dry air if humidity measurement missing
        l_st(nd)=-(u_st(nd)**3*theta(nd))/  &
            ((kappa*g*(h0(nd)+0.07*0.))/(rho(nd)*cp))
!              write (*,*)"L_st trocken"
      ELSE
        l_st(nd) = nan
!              write (*,*)"L_st nix"
      END IF
!              write (*,*)"L_st(nd) = ",L_st(nd)
! convert kg_m^-2_m^-1 to mumol_m^-2_s^-1
      IF (notnan(c0(nd))) THEN
        cn(nd)=1000000./0.044*c0(nd)
      ELSE
        cn(nd) = nan
      END IF
      IF (notnan(c0_err(nd))) THEN
        cn_err(nd)=(1000000./0.044)*c0_err(nd)
      END IF
! convert kg_m^-3 to mumol/mol
      IF (notnan(cco2(nd)).AND. notnan(tl(nd)).AND.  &
            notnan(pp(nd))) THEN
!             M(co2)=44g/mol
!             n(co2)=rho(co2)/M(co2)
!             M(air)=28.96
!             R(air)=287.102
!             n(air)=rho(air)/M(air) = p/(RT*M) = p/T * 1/RM(air)
!             n(co2)/n(air)=[rho(co2)*T*R(air)*M(air)]/[M(co2)*p]
        molco2(nd)=(cco2(nd)*287.102*28.96*tl(nd))/(pp(nd)*44.01)
        molco2(nd)=molco2(nd)*1000000. ! mol/mol -> umol/mol
      ELSE
        molco2(nd) = nan
      END IF
      IF (notnan(cco2_err(nd)).AND. notnan(tl(nd)).AND.  &
            notnan(pp(nd))) THEN
        molco2_err(nd)=(cco2_err(nd)*287.102*28.96*tl(nd)) /(pp(nd)*44.01)
        molco2_err(nd)=molco2_err(nd)*1000000. ! mol/mol->umol/mol
      ELSE
        molco2_err(nd) = nan
      END IF
    END IF
  END DO
  WRITE (tmpstr,*) 'read ',nf,' flux data from '//trim(filnam)
  CALL log_verbose(tmpstr)
ELSE
  CALL log_critical('flux data file missing or corrupt:'//trim(filnam))
  STOP
END IF
CLOSE(flxfid)

! test if files are consistent

terr=.false.
DO i=1,nd
  DO j=1,3
    IF (flxtime(1,j,i) /= flgtime(1,j,i)) terr=.true.
  END DO
  IF (terr) THEN
    WRITE (tmpstr,'(a,x,i3,2(x,i2))')  &
        'flux data and flag time inconsistent at:', (flxtime(1,j,i),j=1,3)
    CALL log_critical(tmpstr)
    STOP
  END IF
  DO j=1,3
    IF (flxtime(1,j,i) /= inttime(1,j,i)) terr=.true.
  END DO
  IF (terr) THEN
    WRITE (tmpstr,'(a,x,i3,2(x,i2))')  &
        'ERROR: flux data and interval time inconsistent at:',  &
        (flxtime(1,j,i),j=1,3)
!    WRITE (*,*)(flxtime(1,j,i),j=1,3),'=/=',(inttime(1,j,i),j=1,3)
    CALL log_critical(tmpstr)
    STOP
  END IF
END DO
CALL log_verbose('file time consitency checked ok')

! read source area

IF (.NOT.disable(fkm)) THEN
  nsrc=0
  poltmp=polname
!       loop files
  DO WHILE (len_trim(poltmp) > 0)
    poltmp=adjustl(poltmp)
    nsrc=nsrc+1
    np(nsrc)=0
    IF (INDEX(poltmp,",")>0) THEN
      j=INDEX(poltmp,",")-1
    ELSE
      j=len_trim(poltmp)
    END IF
    filnam=trim(ppath)//'/'//trim(poltmp(1:j))
    CALL log_info('read source area  file:'//trim(filnam))
    OPEN(polfid,FILE=trim(filnam),STATUS="old")
    IOSTAT=0
    DO WHILE (IOSTAT == 0)
      READ (polfid,'(a)',IOSTAT=IOSTAT) line
! ignore pure comment lines and EOF
      IF (IOSTAT == 0) THEN
! strip leading blanks
        line=adjustl(line)
! strip appended comments
        IF (INDEX(line,'#') == 1) THEN
          line=""
        ELSE IF (INDEX(line,'#') > 1) THEN
          line=line(1:INDEX(line,'#')-1)
        END IF
        IF (len_trim(line) > 0) THEN
          READ (line,*,IOSTAT=iotmp) xtmp,ytmp
        ELSE
          iotmp=-1
        END IF
        IF (iotmp == 0) THEN
          xp(nsrc,np(nsrc)+1)=xtmp
          yp(nsrc,np(nsrc)+1)=ytmp
          np(nsrc)=np(nsrc)+1
          WRITE (tmpstr,*)'source polygon #',nsrc,":"  &
              ,np(nsrc),xp(nsrc,np(nsrc)),yp(nsrc,np(nsrc))
          CALL log_debug(tmpstr)
        ELSE
          CALL log_debug('ignoring coordinate :'//trim(line))
        END IF
      END IF
    END DO
    CLOSE(polfid)
    IF (INDEX(poltmp,",")>0) THEN
      poltmp=poltmp(INDEX(poltmp,",")+1:len_trim(poltmp))
    ELSE
      poltmp=""
    END IF
  END DO
END IF

! Quality checks

flag2=0
DO k=1,nd
  WRITE (tmpstr,*)'post-processing:',(flxtime(1,j,k),j=1,3)
  CALL log_info(tmpstr)
! i. mean vertical wind
  IF (.NOT.disable(mnw)) THEN
!           write (*,*)(flxtime(1,j,k),j=1,3),abs(wmean(k))
    qm2(qmmnw,k)=ABS(wmean(k))
    IF (notnan(wmean(k))) THEN
      IF (ABS(wmean(k)) > wlimit1) THEN
        WRITE (tmpstr,*)'mean w: limit1 exeed at',(flxtime(1,j,k),j=1,3)
        CALL log_verbose(tmpstr)
        flag2(:,mnw,k)=1
      END IF
      IF (ABS(wmean(k)) > wlimit2) THEN
        WRITE (tmpstr,*)'mean w: limit2 exeed at',(flxtime(1,j,k),j=1,3)
        CALL log_verbose(tmpstr)
        flag2(:,mnw,k)=2
      END IF
    ELSE
      WRITE (tmpstr,*)'mean w: missing',(flxtime(1,j,k),j=1,3)
      CALL log_warning(tmpstr)
      flag2(:,mnw,k)=2
    END IF
  END IF
! ii. integr. turb. characteristics after Foken & Wichura
  IF (.NOT.disable(itc)) THEN
    f=2.*omega*SIN(lat*deg2rad)
    IF (notnan(h0(k)).AND. notnan(rho(k)).AND.rho(k) /= 0..AND.  &
          notnan(u_st(k)).AND.u_st(k) /= 0.) THEN
      t_st=h0(k)/(rho(k)*cp*u_st(k))
    ELSE
      t_st = nan
    END IF
    IF (notnan(e0(k)).AND. notnan(rho(k)).AND.rho(k) /= 0..AND.  &
          notnan(u_st(k)).AND.u_st(k) /= 0.) THEN
      q_st=e0(k)/(rho(k)*l_v*u_st(k))
    ELSE
      q_st = nan
    END IF
!           write (*,*)'qcitc',(z_m-d_0)/L_st(k),u_st(k),T_st,q_st
    DO ival=1,6
      itcm = nan
      itcc = nan
      IF (ival == ux) THEN
!             test u
        IF (notnan(sigma(ux,k)).AND.  &
              notnan(u_st(k)).AND.u_st(k) /= 0..AND.  &
              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
          itcm=sigma(ux,k)/u_st(k)
          itcc=itc_u((z_m-d_0)/l_st(k),u_st(k),f)
        ELSE
          itcm=nan
          itcc=nan
        END IF
      ELSE IF (ival == uz) THEN
!             test w
        IF (notnan(sigma(uz,k)).AND.  &
              notnan(u_st(k)).AND.u_st(k) /= 0..AND.  &
              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
          itcm=sigma(uz,k)/u_st(k)
          itcc=itc_w((z_m-d_0)/l_st(k),u_st(k),f)
        ELSE
          itcm=nan
          itcc=nan
        END IF
      ELSE IF (ival == h2o) THEN
!             test q
        IF (notnan(sigma(h2o,k)).AND. notnan(q_st).AND.q_st /= 0..AND.  &
              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
          itcm=ABS(sigma(h2o,k)/q_st)
          itcc=itc_t((z_m-d_0)/l_st(k))
        ELSE
          itcm=nan
          itcc=nan
        END IF
      ELSE IF (ival == ts) THEN
!             test t
        IF (notnan(sigma(ts,k)).AND. notnan(t_st).AND.t_st /= 0..AND.  &
              notnan(l_st(k)).AND.l_st(k) /= 0.) THEN
          IF (ABS(h0(k)) < itchmin) THEN
!                dont appply test if  if |H0| > 10 W/m^2
            itcm=1.
            itcc=1.
          ELSE
            itcm=ABS(sigma(ts,k)/t_st)
            itcc=itc_t((z_m-d_0)/l_st(k))
          END IF
        ELSE
          itcm=nan
          itcc=nan
        END IF
      ELSE
!             no test for v and co2
        itcm=1.
        itcc=1.
      END IF
      IF (notnan((itcc)).AND. notnan(itcm).AND.itcm /= 0) THEN
        ditc=ABS(itcc-itcm)/ABS(itcc)
        IF (ditc/=ditc) THEN
          WRITE (tmpstr,*) 'ITC unexplained nan in',val(ival)
          CALL log_verbose(tmpstr)
        END IF
      ELSE
        ditc = nan
!              write(*,*)'!!   explained nan:',val(ival),itcm,itcc
      END IF
!            if (ival.eq.ux.or.ival.eq.uz) then
!              write(*,*)'z_m',z_m,' d_0',d_0,' L_st(k)',L_st(k)
!              write(*,*)'z/L',(z_m-d_0)/L_st(k),' u*',u_st(k),' f',f
!            endif
      IF (ival == 1) THEN
        qm2(qmitu,k)=ditc
      ELSE IF (ival == 3) THEN
        qm2(qmitw,k)=ditc
      ELSE IF (ival == 5) THEN
        qm2(qmitq,k)=ditc
      ELSE IF (ival == 6) THEN
        qm2(qmitt,k)=ditc
      END IF
!             write (*,*)val(ival),sigma(ival,k),ditc
      IF (ditc > itclim1) THEN
        flag2(ival,itc,k)=1
      END IF
      IF (ditc > itclim2) THEN
        WRITE (tmpstr,*)'ITC: limit exeeded ',val(ival),ditc
        CALL log_verbose(tmpstr)
        flag2(ival,itc,k)=2
      ELSE IF (isnan(ditc)) THEN
        WRITE (tmpstr,*)'ITC: undefined ',val(ival)
        CALL log_verbose(tmpstr)
        flag2(ival,itc,k)=1
      END IF
    END DO
  END IF
! iii. excluded sector wind direction
  IF (.NOT.disable(exs)) THEN
    IF (nex > 0) THEN
      DO i=1,nex
        IF (dd(k) > ex(1,i).AND.dd(k) < ex(2,i)) THEN
          flag2(:,exs,k)=2
          WRITE (tmpstr,*)'wind direction from excluded sector:' ,dd(k)
          CALL log_verbose(tmpstr)
        END IF
      END DO
    END IF
  END IF
! iv. footprint model after Kormann & Meixner
!  IF (.NOT.disable(fkm)) THEN
!    IF (notnan(dd(k)).AND. notnan(ff(k)).AND.ff(k) > 0..AND.  &
!          notnan(sigma(uz,k)).AND.sigma(uz,k) > 0..AND.  &
!          notnan(u_st(k)).AND.u_st(k) > 0..AND. notnan(l_st(k))) THEN
!      CALL int_phi(nsrc,xp,yp,np,dd(k)  &
!          ,z_m-d_0,sigma(uz,k),ff(k),u_st(k),l_st(k) ,in(:,k),xmax(k))
!      qm2(qmfkf,k)=in(1,k)
!      qm2(qmfkx,k)=xmax(k)
!      IF (in(1,k) < minfoot) THEN
!        WRITE (*,*)'footprint (K&M) off source #1 area' ,in(1,k)
!        flag2(:,fkm,k)=2
!!             else
!!               write (*,*)'footprint (K&M) fraction:      '
!!      &               ,in
!      END IF
!    ELSE
!      qm2(qmfkf,k)=0.
!      qm2(qmfkx,k)=0.
!      WRITE (*,*)'footprint (K&M) indefinite'
!      flag2(:,fkm,k)=2
!    END IF
!  END IF
! iv. exessive error
  IF (.NOT.disable(exe)) THEN
    h0_errthr=SQRT(herrmin**2+(herrfac*h0(k))**2)
    e0_errthr=SQRT(eerrmin**2+(eerrfac*e0(k))**2)
    c0_errthr=SQRT(cerrmin**2+(cerrfac*c0(k))**2)
    tauerrthr=SQRT(terrmin**2+(terrfac*(rho(k)*u_st(k)**2))**2)
    tauerr=rho(k)*2.*u_st(k)*u_st_err(k)
    IF (h0_err(k) > h0_errthr) THEN
      WRITE (tmpstr,*)'exessive error in sensible heat flux:'  &
          ,h0_err(k)/ABS(h0(k))*100.,'%'
      CALL log_verbose(tmpstr)
      flag2(ts,exe,k)=2
    END IF
    IF (e0_err(k) > e0_errthr) THEN
      WRITE (tmpstr,*)'exessive error in   latent heat flux:'  &
          ,e0_err(k)/ABS(e0(k))*100.,'%'
      CALL log_verbose(tmpstr)
      flag2(h2o,exe,k)=2
    END IF
    IF (c0_err(k) > c0_errthr) THEN
      WRITE (tmpstr,*)'exessive error in           CO2 flux:'  &
          ,c0_err(k)/ABS(c0(k))*100.,'%'
      CALL log_verbose(tmpstr)
      flag2(co2,exe,k)=2
    END IF
    IF (tauerr > tauerrthr) THEN
      WRITE (tmpstr,*)'exessive error in      momentum flux:'  &
          ,tauerr/(rho(k)*u_st(k)**2)*100.,'%'
      CALL log_verbose(tmpstr)
      flag2(ux:uy,exe,k)=2
    END IF
  END IF
!call flush()
END DO

! Apply quality flags

del=0
fverb=1
DO k=1,nd
  WRITE (tmpstr,*)'applying flags:',(flxtime(1,j,k),j=1,3)
  CALL log_info(tmpstr)
  DO iflx=1,nflx
    CALL log_verbose('... for flux:'//flx(iflx))
! test flag dependences
    tfn=0
    DO iv=1,nval
      DO it=1,ntst
        tfn=tfn+1
        tfnam(tfn)=val(iv)//'_'//tst(it)
        tfval(tfn)=flag1(iv,it,k)
      END DO
      DO it=1,npts
        tfn=tfn+1
        tfnam(tfn)=val(iv)//'_'//pts(it)
        tfval(tfn)=flag2(iv,it,k)
      END DO
    END DO
    CALL fapply (tfn,tfnam,tfval,frules(iflx),flag(iflx,k))
  END DO
!       run fapply only once verbosely
  IF (fverb > 0) fverb=0
! flux flag interdependences
  flagtmp=flag(:,k)
  CALL flinter(nflx,flx,trim(irules),flagtmp,flag(:,k))
! delete bad flux values
  IF (flag(flt,k) >= kill) THEN
    u_st(k) = nan
    u_st_err(k) = nan
    del(flt)=del(flt)+1
  END IF
  IF (flag(flh,k) >= kill) THEN
    h0(k) = nan
    h0_err(k) = nan
    del(flh)=del(flh)+1
  END IF
  IF (flag(fle,k) >= kill) THEN
    e0(k) = nan
    e0_err(k) = nan
    del(fle)=del(fle)+1
  END IF
  IF (flag(flc,k) >= kill) THEN
    c0(k) = nan
    c0_err(k) = nan
    cn(k) = nan
    cn_err(k) = nan
    del(flc)=del(flc)+1
  END IF
END DO

! wite flags to flags file

OPEN(ff2fid,FILE=trim(opath)//'/'//trim(ff2name),STATUS="replace")
IF (nsrc <= 1) THEN
  srcstr =""
ELSE
  WRITE (srcstr,'(''SRC'',I2.2,999(X,''SRC'',I2.2))')(i,i=1,nsrc)
END IF
WRITE (ff2fid,'(999(x,a))') 'doy1 h1 m1 doy2 h2 m2',  &
    ((val(iv)//'_'//pts(ipts),iv=1,nval),ipts=1,npts), (q2n(iq2),iq2=1,nq2),  &
    trim(srcstr)
IF (nsrc <= 1) THEN
  WRITE (FMT,'(a,i3.3,a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
      ,nval*npts,'(x,i1),' ,nq2,'(x,g11.4))'
ELSE
  WRITE (FMT,'(a,i3.3,a,i3.3,a,i3.3,a)') '(2(i3.3,x,i2.2,x,i2.2,x),'  &
      ,nval*npts,'(x,i1),' ,nq2,'(x,g11.4)'  &
      ,nsrc,'(x,g11.4))'
END IF
DO k=1,nd
  IF (nsrc <= 1) THEN
    WRITE(ff2fid,FMT) (flxtime(1,i,k),i=1,3),  &
        (flxtime(2,i,k),i=1,3), ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),  &
        (qm2(iq2,k),iq2=1,nq2)
  ELSE
    WRITE(ff2fid,FMT) (flxtime(1,i,k),i=1,3),  &
        (flxtime(2,i,k),i=1,3), ((flag2(iv,ipts,k),iv=1,nval),ipts=1,npts),  &
        (qm2(iq2,k),iq2=1,nq2), (in(i,k),i=1,nsrc)
  END IF
END DO
CLOSE(ff2fid)

! write output data

IOSTAT=0
filnam=trim(opath)//'/'//trim(outname)
OPEN(outfid,FILE=trim(filnam),STATUS="replace")
FMT='(2(I3,1X,2(I2,1X)),'// '4(3(G15.5:,1X)),'//  &
    '13(2(G15.5:,1X)))'
WRITE (outfid,'(a)') '# EC-FRAME version '//version//  &
    'generated '//timestr(time8())
WRITE (outfid,'(a)') 'DOY Hr Mn '//  &
    'DOY Hr Mn     '// 'UStar_qc        dUStar_qc       '//  &
    'UStar_flag      '// 'H_qc            dH_qc           '//  &
    'H_flag          '// 'LvE_qc          dLvE_qc         '//  &
    'LvE_flag        '// 'FCO2_qc         dFCO2           '//  &
    'FCO2_flag       '// 'FmolCO2_qc      dFmolCO2        '//  &
    'Dir             Mean(vectorU)   '// 'Thetason        Mean(q)         '//  &
    'CO2Mixr         dCO2Mixr        '// 'rho             LStar           '//  &
    'FPTarget        '// 'pres            '
WRITE (outfid,'(a)') '-   -  -  '//  &
    '-   -  -      '// '[m/s]           [m/s]           '//  &
    '[index]         '// '[W/m^2]         [W/m^2]         '//  &
    '[index]         '// '[W/m^2]         [W/m^2]         '//  &
    '[index]         '// '[kg/m^2]        [kg/m^2]        '//  &
    '[index]         '// '[umol/m^2]      [umol/m^2]      '//  &
    '[deg]           [m/s]           '// '[K]             [kg/kg]         '//  &
    '[umol/mol]      [umol/mol]      '// '[kg/m^3]        [m]             '//  &
    '[percent]       '// '[hPa]           '
DO k=1,nd
  outval=(/ u_st(k),u_st_err(k),REAL(flag(flt,k)),  &
           h0(k),h0_err(k),REAL(flag(flh,k)),  &
           e0(k),e0_err(k),REAL(flag(fle,k)),  &
           c0(k),c0_err(k),REAL(flag(flc,k)),  &
           cn(k),cn_err(k),  &
           dd(k),ff(k), theta(k),q(k),  &
           molco2(k),molco2_err(k), rho(k),l_st(k),  &
           in(1,k)*100., pp(k)/100.  &
      /)
  DO i=1,23
    IF (isnan(outval(i))) outval(i)=dummy
  END DO
  WRITE(outfid,FMT) (flxtime(1,i,k),i=1,3),  &
      (flxtime(2,i,k),i=1,3), outval(1:noutval)
END DO
CLOSE(outfid)
!     statistics
DO iflx=1,nflx
  WRITE (tmpstr,*)'flux '//flx(iflx)//  &
      ' eliminated:',100.*REAL(del(iflx))/REAL(nd),'%'
  CALL log_info(tmpstr)
END DO

!     look at the clock
CALL log_verbose('finished at '//ctime(INT(time8())))

!----------------------------------------------------------------------
contains
!----------------------------------------------------------------------


!----------------------------------------------------------------------
! Integral Turbulence Characteristics:   Universal Funtions

REAL FUNCTION itc_u(zeta,ust,f)
! Combined Thomas (2001) & Foken (1997), as in TK3
REAL, INTENT(IN) :: zeta,ust,f
REAL :: res
REAL :: zplus=1.0
IF (zeta < -0.2) THEN
  res=4.15*(-zeta)**(1./8.)
ELSE IF (zeta < 0.4) THEN
  res=0.44*LOG(zplus*f/ust)+6.3
ELSE
  res=2.7
END IF
itc_u=res
END FUNCTION

!       real function itc_u(zeta,ust,f)
! c Thomas & Foken (2002)
!       real , intent(in) zeta,ust,f
!       real res
!       real zplus=1.0
!       if (zeta.lt.-3.0) then
!         res=nan
!       elseif (zeta.lt.-0.2) then
!         res=4.15*(-zeta)**(1./8.)
!       elseif (zeta.lt.0.4) then
!         res=0.44*log(zplus*f/ust)+6.3
!       else
!         res=nan
!       endif
!       itc_u=res
!       end function

!       real function itc_u(zeta)
! c Foken & Wichura (1996), refered to as Foken (1991) but
! c NOT in Foken (1991)
!       real , intent(in) zeta
!       real res
!       if (zeta.lt.-1.) then
!         res=2.83*(-zeta)**(1./6.)
!       elseif (zeta.lt.-0.0625) then
!         res=2.83*(-zeta)**(1./8.)
!       elseif  (zeta.lt.0.) then
!         res=1.99
!       else
!         res=nan
!       endif
!       itc_u=res
!       end function


REAL FUNCTION itc_w(zeta,ust,f)
! Combined Thomas (2001) & Foken (1997), as in TK3
REAL, INTENT(IN) :: zeta,ust,f
REAL :: res
REAL :: zplus=1.0
IF (zeta < -0.2) THEN
  res=2.0*(-zeta)**(1./8.)
ELSE IF (zeta < 0.4) THEN
  res=0.21*LOG(zplus*f/ust)+3.1
ELSE
  res=1.3
END IF
itc_w=res
END FUNCTION

!       real function itc_w(zeta,ust,f)
! c Thomas & Foken (2002)
!       real , intent(in) zeta,ust,f
!       real res
!       real zplus=1.0
!       if (zeta.lt.-3.0) then
!         res=nan
!       elseif (zeta.lt.-0.2) then
!         res=1.30*(1.-2.*zeta)**(1./3.)
!       elseif (zeta.lt.0.4) then
!         res=0.21*log(zplus*f/ust)+3.1
!       else
!         res=nan
!       endif
!       itc_w=res
!       end function

!       real function itc_w(zeta)
! c Foken (1991)
! c Foken & Wichura (1996), Table 4
!       real , intent(in) zeta
!       real res
!       if (zeta.lt.-1.) then
!         res=2.00*(-zeta)**(1./6.)
!       elseif (zeta.lt.-0.0625) then
!         res=2.00*(-zeta)**(1./8.)
!       elseif (zeta.lt.0.) then
!         res=1.41
!       else
!         res=nan
!       endif
!       itc_w=res
!       end function

REAL FUNCTION itc_t(zeta)
! Thomas & Foken (2002)
! also as in TK3
REAL, INTENT(IN) :: zeta
REAL :: res
IF (zeta < -1.) THEN
  res=1.00*ABS(zeta)**(-1./3.)
ELSE IF (zeta < -0.0625) THEN
  res=1.00*ABS(zeta)**(-1./4.)
ELSE IF (zeta < 0.02) THEN
  res=0.50*ABS(zeta)**(-1./2.)
ELSE
  res=1.40*ABS(zeta)**(-1./4.)
END IF
itc_t=res
END FUNCTION

!       real function itc_t(zeta)
! c Foken (1991)
! c Foken & Wichura (1996) Table 4
!       real , intent(in) zeta
!       real res
!       if (zeta.lt.-1.) then
!         res=1.00*(-zeta)**(-1./3.)
!       elseif (zeta.lt.-0.0625) then
!         res=1.00*(-zeta)**(-1./4.)
!       elseif (zeta.lt.0.) then
!         res=0.50*(-zeta)**(-1./2.)
!       endif
!       itc_t=res
!       end function
! c----------------------------------------------------------------------
! c Stability Functions
! c
!       real function phi_h(zeta)
! c Businger 1971, recacultated by Hostrom, 1988
!       real , intent(in) zeta
!       real res
!       if (zeta.gt.0) then
!         res=0.95+7.8*zeta
!       else if (zeta.lt.0) then
!         res=0.95*(1.-11.6*zeta)**(-1./2.)
!       else
!         res=1.
!       endif
!       phi_h=res
!       end function

!       real function phi_m(zeta)
! c Businger 1971, recacultated by Hostrom, 1988
!       real , intent(in) zeta
!       real res
!       if (zeta.gt.0) then
!         res=1.+6.0*zeta
!       else if (zeta.lt.0) then
!         res=(1.-19.3*zeta)**(-1./4.)
!       else
!         res=1.
!       endif
!       phi_m=res
!       end function
!----------------------------------------------------------------------
SUBROUTINE postconfig(qccfile,path,prefix)

! get config values for quality checks

IMPLICIT NONE
CHARACTER (LEN=*), INTENT(IN) :: qccfile,path,prefix

CHARACTER (LEN=1024) :: istr,tmpstr
CHARACTER (LEN=1024) :: iline,filename
CHARACTER (LEN=32)   :: token
INTEGER               :: i,IOSTAT,ival,iflx
REAL                  :: value
LOGICAL               :: FILE

! first set defaults

! inst. position
!     set in main configutation file, if needed
! i. mean vertical wind
wlimit1=0.1
wlimit2=0.15
! ii. integr. turb. characteristics after Foken & Wichura
itclim1=0.3
itclim2=1.0
itchmin=10.
! iii. excluded sector wind direction
!     no default
! iv. footprint model after Kormann & Meixner
!      z_m=36.
!      d_0=24.
minfoot=0.70
! iv. exessive error
herrmin=15.
herrfac=0.3
eerrmin=15.
eerrfac=0.3
cerrmin=6.5E-8
cerrfac=0.3
terrmin=0.05
terrfac=0.12
! flux-flag dependecies
frutmp(flt)='ux__lim uy__lim uz__lim '// 'ux__srvh2 uy__srvh2 uz__srvh2 '//  &
    'ux__fws uy__fws '// 'uz__mnwi1 uz__mnwh2 '//  &
    'ux__exs '// 'ux__itc uz__itc'
frutmp(flh)='ts__lim uz__lim '// 'ts__srvh2 uz__srvh2 '//  &
    'ts__fws '// 'uz__mnwi1 uz__mnwh2 '//  &
    'ux__exs '// 'uz__itc'
frutmp(fle)='h2o_lim uz__lim '// 'h2o_srvh2 uz__srvh2 '//  &
    'h2o_fws '// 'uz__mnwi1 uz__mnwh2 '//  &
    'ux__exs '// 'uz__itc'
frutmp(flc)='co2_lim uz__lim '// 'co2_srvh2 uz__srvh2 '//  &
    'co2_fws '// 'uz__mnwi1 uz__mnwh2 '//  &
    'ux__exs '// 'uz__itc'
! flux-flag interdependecies
irutmp='h_0ie_0 fc2ie_0'

! then read configuartion file if present

! decide to read separate file of command buffer
IF (trim(qccfile) /= '-') THEN
  FILE=.true.
ELSE
  FILE=.false.
END IF
!       write (*,*)'#',qccfile,'#',path,'#',prefix,'#',file
! open file if needed
IF (FILE) THEN
  filename=trim(path)//'/'//trim(qccfile)
  OPEN (qccfid,FILE=qccfile,STATUS='old',IOSTAT=IOSTAT)
! if found use file else use defaults
  IF (IOSTAT == 0) THEN
    CALL log_verbose('using qc configuration file '//trim(qccfile))
  ELSE
    CALL log_critical('failed to open qc configuration file: '//trim(qccfile))
    STOP
  END IF
ELSE
  CALL log_verbose('reading qc configuration from command buffer')
END IF
! loop declarations
IOSTAT=0
iconf=1
DO WHILE (IOSTAT == 0)
  token=''
  value=nan
  IF (FILE) THEN
! get one declaration from file
    READ (qccfid,'(a)',IOSTAT=IOSTAT) iline
! ignore comment lines and EOF
    IF (IOSTAT == 0.AND.INDEX(iline,'#') /= 1) THEN
! strip appended comments
      IF (INDEX(iline,'#') > 1) THEN
        iline=iline(1:INDEX(iline,'#')-1)
      END IF
!           strip leading blanks
      DO WHILE (iline(1:1) == ' '.AND.len_trim(iline) > 1)
        iline=iline(2:len_trim(iline))
      END DO
!           cut remaning string at first space
      IF (len_trim(iline) > 0 .AND. INDEX(iline,' ') < len_trim(iline)) THEN
!               write (*,*)trim(iline)
        token=iline(1:(INDEX(iline,' ')-1))
        istr=iline((INDEX(iline,' ')+1):len_trim(iline))
        iotmp=0
        READ(istr,*,IOSTAT=iotmp) value
      ELSE
        iotmp=2
        token=trim(iline)
      END IF
    ELSE
      iotmp=1
      token=""
    END IF
  ELSE
! get one declaration from command buffer
    token=upcase(trim(conftok(iconf)))
    istr=getconf(token,nconf,conftok,confstor)
    READ(istr,*,IOSTAT=iotmp) value
    IF (INDEX(token,trim(upcase(prefix))) /= 1) THEN
      token=''
      iotmp=1
    ELSE
      token=token(len_trim(prefix)+1:)
    END IF
  END IF
  IF (iotmp /= 0) THEN
    value=nan
    ival=0
  ELSE
    ival=nint(value)
  END IF
! ignore others
  IF (token == '') THEN
! i. mean vertical wind
  ELSE IF (trim(token) == upcase('wlimit1')) THEN
    wlimit1=value
  ELSE IF (trim(token) == upcase('wlimit2')) THEN
    wlimit2=value
! ii. integr. turb. characteristics after Foken & Wichura
  ELSE IF (trim(token) == upcase('itclim1')) THEN
    itclim1=value
  ELSE IF (trim(token) == upcase('itclim2')) THEN
    itclim2=value
  ELSE IF (trim(token) == upcase('itchmin')) THEN
    itchmin=value
! iii. excluded sector wind direction
!     set in main configutation file, if needed
! iv. footprint model after Kormann & Meixner
!      z_m=36.
!      d_0=24.
  ELSE IF (trim(token) == upcase('minfoot')) THEN
    minfoot=value
! iv. exessive error
  ELSE IF (trim(token) == upcase('terrmin')) THEN
    terrmin=value
  ELSE IF (trim(token) == upcase('terrfac')) THEN
    terrfac=value
  ELSE IF (trim(token) == upcase('herrmin')) THEN
    herrmin=value
  ELSE IF (trim(token) == upcase('herrfac')) THEN
    herrfac=value
  ELSE IF (trim(token) == upcase('eerrmin')) THEN
    eerrmin=value
  ELSE IF (trim(token) == upcase('eerrfac')) THEN
    eerrfac=value
  ELSE IF (trim(token) == upcase('cerrmin')) THEN
    cerrmin=value
  ELSE IF (trim(token) == upcase('cerrfac')) THEN
    cerrfac=value
! flux-flag dependecies
  ELSE IF (trim(token) == upcase('flagrule')) THEN
    line=adjustl(unquote(istr))
    iflx=-1
    DO i=1,nflx
!                 write (*,*),flx(i),index(trim(line),flx(i))
      IF (INDEX(line,flx(i)) == 1) THEN
        iflx=i
      END IF
    END DO
    IF (iflx > 0) THEN
      frutmp(iflx)=adjustl(line(4:))
    ELSE
      CALL log_error('no flux in flagrule:'//line)
    END IF
  ELSE IF (trim(token) == upcase('interrule')) THEN
    irutmp=adjustl(unquote(istr))
! flag kill value
  ELSE IF (trim(token) == upcase('kill')) THEN
    kill=nint(value)
  ELSE
    CALL log_verbose('WARNING: unkown config value: '//token)
  END IF
  iconf=iconf+1
  IF (.NOT.FILE.AND.iconf > nconf) THEN
    IOSTAT=-2
  END IF
END DO
IF (FILE) THEN
  CLOSE(qccfid)
END IF
WRITE (tmpstr,*) 'done reading qc configuration values:',iconf-1
CALL log_verbose(tmpstr)

! skip flux-flag dependecies if user settings are found
DO iflx=1,nflx
  IF (len_trim(frules(iflx)) == 0) THEN
    CALL log_verbose('use flagrules from qc configuration for '//  &
        flx(iflx))
    frules(iflx)=frutmp(iflx)
  ELSE
    CALL log_verbose('use flagrules from command line for '//  &
        flx(iflx))
  END IF
END DO
IF (len_trim(irules) == 0) THEN
  CALL log_verbose('use interrules from qc configuration')
  irules=irutmp
ELSE
  CALL log_verbose('use interrules from command line')
END IF
CLOSE(29)
END SUBROUTINE
!----------------------------------------------------------------------
SUBROUTINE fapply(nf,fnam,fval,rstr,outf)

INTEGER, INTENT(IN) :: nf,fval(nf)
INTEGER, INTENT(OUT) :: outf
CHARACTER (LEN=7), INTENT(IN) :: fnam(nf)
CHARACTER (LEN=*), INTENT(IN) :: rstr

INTEGER               :: i,j,ll,thr
CHARACTER (LEN=1)    :: action
CHARACTER (LEN=1024) :: tmpstr
CHARACTER (LEN=2048) :: str

str=rstr ! dereference
outf=0
DO WHILE (len_trim(str) > 0)
  str=adjustl(str)
  CALL log_debug('#'//trim(str)//'#')
  DO
    IF (str(1:1) == " ".OR.len_trim(str) == 0) EXIT
    i=-1
    DO j=1,nf
      IF (str(1:7) == fnam(j)) i=j
    END DO
    IF (i == -1) THEN
      CALL log_critical('ERROR: unknown condition in flagrules')
      STOP
    ELSE
    END IF
    ll=INDEX(str," ")
    IF (ll == 8) THEN
      action='u'
      thr=0
    ELSE IF (ll == 10) THEN
      action=str(8:8)
      READ (str(9:9),'(i1)') thr
    ELSE
      action='q'
      thr=0
    END IF
    WRITE (tmpstr,*)'fapply cond ',fnam(i),' action ',action ,' thr ',thr
    CALL log_verbose(tmpstr)
    select case (action)
    case ('u')
    outf=MAX(outf,fval(i))
    IF (fval(i) > 0) THEN
      WRITE (tmpstr,*)'... fapply uses      ',fnam(i),'=',fval(i)
      CALL log_info(tmpstr)
    END IF
    case ('i')
    IF (fval(i) >= thr) THEN
      outf=MIN(2,outf+1)
      WRITE (tmpstr,*)'... fapply increase  ',fnam(i),'=',fval(i)
      CALL log_info(tmpstr)
    END IF
    case ('s')
    IF (fval(i) >= thr) THEN
      outf=1
      WRITE (tmpstr,*)'... fapply soft flag ',fnam(i),'=',fval(i)
      CALL log_info(tmpstr)
    END IF
    case ('h')
    IF (fval(i) >= thr) THEN
      outf=2
      WRITE (tmpstr,*)'... fapply hard flag ',fnam(i),'=',fval(i)
      CALL log_info(tmpstr)
    END IF
    case default
    CALL log_critical('unknown action in fapply')
    STOP
  END select
  str=adjustl(str(ll:))
END DO
END DO
END SUBROUTINE
!----------------------------------------------------------------------
SUBROUTINE flinter(nf,ff,rstr,inpf,outf)
INTEGER, INTENT (IN) :: nf,inpf(nf)
INTEGER, INTENT (OUT) :: outf(nf)
CHARACTER (LEN=3), INTENT(IN) :: ff(nf)
CHARACTER (LEN=*), INTENT(IN) ::  rstr

INTEGER               :: i,j,o
CHARACTER (LEN=1)    ::  r
CHARACTER (LEN=2048) :: str
LOGICAL               :: yes

outf=inpf
str=rstr
DO WHILE (len_trim(str) > 0)
  str=adjustl(str)
  CALL log_debug('#'//trim(str)//'#')
  o=-1
  DO j=1,nf
    IF (str(1:3) == ff(j)) o=j
  END DO
  IF (o == -1) THEN
    CALL log_critical('unknown target flux in FluxInter rules')
    STOP
  ELSE
  CALL log_debug('FluxInter target'//ff(o))
  END IF
  r=str(4:4)
  str=str(5:)
  IF (str(1:1) == " ") THEN
    CALL log_critical('missing condition in FluxInter rules')
    STOP
  END IF
  yes=.true.
  DO
    IF (str(1:1) == " ".OR.len_trim(str) == 0) EXIT
    i=-1
    DO j=1,nf
      IF (str(1:3) == ff(j)) i=j
    END DO
    IF (i == -1) THEN
      CALL log_critical('unknown condition in FluxInter rules')
      STOP
    ELSE
    CALL log_debug('FluxInter condition'//ff(i))
    END IF
    IF (inpf(i) >= 2.AND.yes) THEN
      yes=.true.
      CALL log_debug('                   ... yes')
    ELSE
      yes=.false.
      CALL log_debug('                   ... no')
    END IF
    str=str(4:)
  END DO
  IF (yes) THEN
    SELECT CASE (r)
      CASE ('d')
        outf(o)=2
        CALL log_verbose('... FluxInter mark bad '//ff(o))
      CASE ('i')
        outf(o)=MIN(2,outf(o)+1)
        CALL log_verbose('... FluxInter increase '//ff(o))
      CASE DEFAULT
        CALL log_critical('unknown action in FluxInter rules')
        STOP
    END SELECT
  END IF
END DO
END SUBROUTINE
!----------------------------------------------------------------------
SUBROUTINE usage ()
  WRITE (0,*) 'usage: ec_post [-h] [-v LEVEL]'// &
               ' [CONFIG]'
  WRITE (0,*) ''
  WRITE (0,*) 'options:'
  WRITE (0,*) '         -h        : show this help'
  WRITE (0,*) '         -v LEVEL  : verbosity level [1]'
  WRITE (0,*) '         CONFIG    :ec-pack main config file'
  STOP
END SUBROUTINE
!----------------------------------------------------------------------
END PROGRAM ec_post
