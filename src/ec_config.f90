!----------------------------------------------------------------------
module ec_config
!----------------------------------------------------------------------
  USE ec_common
  IMPLICIT NONE

  ! special characters
  CHARACTER (LEN=1), PARAMETER :: cmtchar='#'
  CHARACTER (LEN=1), PARAMETER :: contchar='\'
  CHARACTER (LEN=1), PARAMETER :: storchar=char(10) ! newline

  ! configuration buffer
!  INTEGER, PARAMETER         :: lenbuf=32768
  INTEGER, PARAMETER         :: lentok=32
  INTEGER, PARAMETER         :: lenval=8192
  INTEGER, PARAMETER         :: lenstor=128000
  CHARACTER (LEN=:), ALLOCATABLE     :: confbuf
  ! configuration
  INTEGER, PARAMETER         :: mconf=512
  CHARACTER (LEN=8),PARAMETER:: sonprefix= 'soncal. '
  CHARACTER (LEN=8),PARAMETER:: coupprefix='coupcal.'
  CHARACTER (LEN=8),PARAMETER:: hygprefix= 'hygcal. '
  CHARACTER (LEN=8),PARAMETER:: co2prefix= 'co2cal. '
  CHARACTER (LEN=8),PARAMETER:: parprefix= 'par.    '
  CHARACTER (LEN=8),PARAMETER:: qc_prefix= 'qcconf. '
  CHARACTER (LEN=8),PARAMETER:: sccprefix= 'slowfmt.'
  CHARACTER (LEN=8),PARAMETER:: fccprefix= 'fastfmt.'
  INTEGER :: nconf,ndefault
  CHARACTER (LEN=lentok)        :: conftok(mconf),defaulttok(mconf)
!  CHARACTER (LEN=lenval)        :: confval(mconf),defaultval(mconf)
  CHARACTER (LEN=lenstor)       :: confstor,defaultstor


!----------------------------------------------------------------------
  CONTAINS
!----------------------------------------------------------------------


  !----------------------------------------------------------------------
  SUBROUTINE mergeconf(nc,ctok,cval,nd,dtok,dval)
  !----------------------------------------------------------------------
  !     fill configuration routine to read configutaion into buffer array
  !     inout:nc (# configration statements) : int
  !           ctok (configuration tokens)    : char*(*)
  !           cval (config value strings)    : char*(*)
  !     in:   nd (# default config statemts) : int
  !           dtok (default conf tokens)    : char*(*)
  !           dval (default conf strings)    : char*(*)
    IMPLICIT NONE
    INTEGER, INTENT(INOUT)                :: nc
    CHARACTER (LEN=lentok), INTENT(INOUT) :: ctok(mconf)
    CHARACTER (LEN=lenval), INTENT(INOUT) :: cval(mconf)
    INTEGER, INTENT(IN)                   :: nd
    CHARACTER (LEN=lentok), INTENT(INOUT) :: dtok(mconf)
    CHARACTER (LEN=lenval), INTENT(INOUT) :: dval(mconf)

    INTEGER i,n

    ! make sure that the current configuration contains only
    ! legal tokens, i.e. tokens that occur in the default config
    !
    DO i=1,nc
      IF (inarr(nd,dtok(1:nd),ctok(i),.FALSE.)==0) THEN
        CALL log_critical('unknown configuration token: '//trim(ctok(i)))
      ELSE
        CALL log_insane('verified configuration token: '//trim(ctok(i)))
      END IF
    END DO

    ! fill missing tokens in current configuration from default config
    !
    n=nc
    DO i=1,nd
      IF (inarr(nc,ctok(1:nc),dtok(i),.FALSE.)==0) THEN
        ! this token must be added to current config
        nc=nc+1
        ctok(nc)=dtok(i)
        cval(nc)=dval(i)
        CALL log_insane(ctok(i)//' from default')
      ELSE
        CALL log_insane(ctok(i)//' from config file')
      END IF
    END DO

    IF (nd/=nc) THEN
      CALL log_critical('different number of tokens in current/default config')
    END IF

    CALL log_debug(str(n)//' of '//str(nc)//' config tokens given in config files')

  END SUBROUTINE mergeconf


!  !----------------------------------------------------------------------
!  SUBROUTINE parsebuf(readconf,nc,ctok,cval)
!  !----------------------------------------------------------------------
!  !     routine to read configutaion into buffer array
!  !     in : readconf (text buffer)         : char*
!  !     out: nc (# configration statements) : int
!  !          ctok (configuration tokens)    : char*(*)
!  !          cval (config value strings)    : char*(*)
!  !----------------------------------------------------------------------
!    IMPLICIT NONE

!    CHARACTER (LEN=lenbuf), INTENT(IN) :: readconf
!    INTEGER, INTENT(OUT)                :: nc
!    CHARACTER (LEN=lentok), INTENT(OUT)   :: ctok(mconf)
!    CHARACTER (LEN=lenval), INTENT(OUT)   :: cval(mconf)

!    CHARACTER (LEN=1), PARAMETER :: cmtchar='#'

!    INTEGER :: i,kindex,il,ir,lbuf
!    CHARACTER (LEN=1024) :: line
!    CHARACTER (LEN=lentok) :: tokline
!    CHARACTER (LEN=lenval) :: valline
!    !     clear arrays
!    DO i = 1,mconf
!      ctok(i)=''
!      cval(i)=''
!    END DO
!    nc=0

!    !     read the data
!    lbuf=len_trim(readconf)
!    il=-1
!    ir=-1
!    DO WHILE (ir < lbuf-1)
!      il=ir+2
!      ir=il+index(readconf(il:),newline)-2
!      IF  (ir>=il .AND. ir<=lbuf ) THEN
!        line=readconf(il:ir)
!        CALL log_insane('raw:'//trim(line))

!        ! strip old-style pre/postprocessor prefix
!        kindex=INDEX(line,'//$')
!        IF (kindex > 1) THEN
!          line(kindex:len_trim(line)-3) =line(kindex+3:len_trim(line))//'   '
!        ELSE IF (kindex == 1) THEN
!          line=line(4:len_trim(line))//'   '
!        END IF

!        ! strip comments
!        kindex=INDEX(line,cmtchar)
!        IF (kindex > 1) THEN
!          line=line(:kindex-1)
!        ELSE IF (kindex == 1) THEN
!          line=''
!        END IF

!        ! strip old-sytle main-config comments
!        kindex=INDEX(line,'//')
!        IF (kindex > 1) THEN
!          line=line(:kindex-1)
!        ELSE IF (kindex == 1) THEN
!          line=''
!        END IF

!        ! only process non-empty lines
!        IF (len_trim(line) > 0) THEN
!          ! find the equality sign
!  !             print *,'>',trim(line),'<'
!          kindex = INDEX(line, '=')
!  !             print *,'>=<',kindex
!          IF (kindex == 0) THEN
!            CALL log_warning('no equality sign found in: '//trim(line))
!            CALL log_warning('assuming an empty line')
!          ELSE
!            ! split into token and value
!  !             print *,'>',line(:kindex-1),'||',line(kindex+1:),'<'
!            tokline=trim(line(:kindex-1))
!            tokline=trim(upcase(unquote(tokline)))
!            valline=trim(line(kindex+1:))
!            valline=trim(unquote(valline))
!            CALL log_insane('>'//trim(tokline)//'<->'//trim(valline)//'<')
!            ! if declaration is unique, it  put into array
!            IF (inarr(nc,ctok,tokline,.FALSE.)==0) THEN
!              nc=nc+1
!              ctok(nc)=trim(tokline)
!              cval(nc)=trim(valline)
!              CALL log_insane('declaration accepted')
!            ELSE
!              CALL log_critical('declaration '//trim(tokline)// &
!                    ' repeated in configuration')
!            ENDIF
!          END IF
!        END IF
!      ELSE
!        CALL log_critical('pointer error reading command buffer '// &
!                           str(il)//' '//str(ir)//' '//str(lbuf))

!      END IF
!    END DO

!  END SUBROUTINE parsebuf

  !----------------------------------------------------------------------
  SUBROUTINE buf2conf(buffer,ntok,tokens,storage)
  !----------------------------------------------------------------------
  !     routine to read configutaion into buffer array
  !     in : buffer (text buffer)         : char*
  !     out: nc (# configration statements) : int
  !          tokens (configuration tokens)  : char*(*)
  !          storage (config value strings) : char*
  !----------------------------------------------------------------------
    IMPLICIT NONE

    CHARACTER (LEN=*), INTENT(IN)    :: buffer
    INTEGER, INTENT(OUT)                   :: ntok
    CHARACTER (LEN=lentok), INTENT(OUT)   :: tokens(mconf)
    CHARACTER (LEN=lenstor), INTENT(OUT)  :: storage


    INTEGER :: l,n,kindex,ptr,lbuf
    CHARACTER (LEN=:),ALLOCATABLE :: line,line2
    CHARACTER (LEN=lentok) :: tokline
    CHARACTER (LEN=lenstor) :: valline
    !     clear arrays
    tokens=''
    storage=''
    ntok=0

    !     read the data
    lbuf=len_trim(buffer)
    ptr=1
    DO WHILE (ptr < lbuf)
      line=''
      n=0
      !continuation line = "\" is last character
      DO WHILE (len_trim(line) == 0 .OR. &
                 line(len_trim(line):len_trim(line)) == contchar )
  !      line2=get1line(buffer(ptr:))
        CALL get1line(buffer(ptr:),l,line2)
        CALL log_insane('raw:'//trim(line2))
        line=trim(line)//trim(line2)
        ptr=ptr+l
        n=n+1
      ENDDO
      IF (n>1) CALL log_insane('assembled:'//trim(line))

      ! strip old-style pre/postprocessor prefix
      kindex=INDEX(line,'//$')
      IF (kindex > 1) THEN
        line(kindex:len_trim(line)-3) =line(kindex+3:len_trim(line))//'   '
      ELSE IF (kindex == 1) THEN
        line=line(4:len_trim(line))//'   '
      END IF

      ! strip comments
      kindex=INDEX(line,cmtchar)
      IF (kindex > 1) THEN
        line=line(:kindex-1)
      ELSE IF (kindex == 1) THEN
        line=''
      END IF

      ! strip old-sytle main-config comments
      kindex=INDEX(line,'//')
      IF (kindex > 1) THEN
        line=line(:kindex-1)
      ELSE IF (kindex == 1) THEN
        line=''
      END IF

      ! only process non-empty lines
      IF (len_trim(line) > 0) THEN
        ! find the equality sign
  !             print *,'>',trim(line),'<'
        kindex = INDEX(line, '=')
  !             print *,'>=<',kindex
        IF (kindex == 0) THEN
          CALL log_warning('no equality sign found in: '//trim(line))
          CALL log_warning('assuming an empty line')
        ELSE
          ! split into token and value
  !             print *,'>',line(:kindex-1),'||',line(kindex+1:),'<'
          tokline=trim(line(:kindex-1))
          tokline=trim(upcase(unquote(tokline)))
          valline=trim(line(kindex+1:))
          valline=trim(unquote(valline))
          CALL log_insane('>'//trim(tokline)//'<->'//trim(valline)//'<')
          ! if declaration is unique, it  put into array
          IF (inarr(ntok,tokens,tokline,.FALSE.)==0) THEN
            ntok=ntok+1
            tokens(ntok)=trim(tokline)
            IF (ntok > 1) THEN
              storage=trim(storage)//storchar
            END IF
            storage=trim(storage)//trim(valline)
            CALL log_insane('declaration accepted')
          ELSE
            CALL log_critical('declaration '//trim(tokline)// &
                  ' repeated in configuration')
          ENDIF
        END IF
      END IF
    END DO

  END SUBROUTINE buf2conf

  !----------------------------------------------------------------------
  FUNCTION getconf(token,tokens,storage) RESULT(res)
  !----------------------------------------------------------------------
    IMPLICIT NONE
    CHARACTER (LEN=*), INTENT(IN) :: token,storage
    CHARACTER (LEN=*), INTENT(IN)   :: tokens(:)
    CHARACTER, ALLOCATABLE :: res
    INTEGER :: i
    i= inarr(SIZE(tokens),tokens,token,.FALSE.)
    IF (i>0) THEN
      res=field(i,storage,storchar,.FALSE.)
    ELSE
      CALL log_critical('requested token '//trim(token)// &
                ' not found in configuration')
    ENDIF
  END FUNCTION getconf

  !----------------------------------------------------------------------
  SUBROUTINE file2buf(fid,buffer)
  !----------------------------------------------------------------------
  !     routine to read configutaion into text buffer
  !     in : fid (file unit)                      : int
  !     out: buffer (configuration file contents) : char*(*)
  !----------------------------------------------------------------------
  IMPLICIT NONE

  INTEGER, INTENT(IN)               :: fid
  CHARACTER (LEN=:), ALLOCATABLE, INTENT(OUT) :: buffer

  INTEGER, PARAMETER :: minc=2

  INTEGER :: i,iinc,IOSTAT
  INTEGER :: infid(minc)
  CHARACTER (LEN=1024) :: line
  CHARACTER (LEN=255) :: parmdir
  CHARACTER (LEN=255) :: incfile(minc)
  CHARACTER (LEN=512) :: dumstring

  !     clear arrays
  buffer=''
  iinc=1
  DO i = 1,minc
    infid(i)=0
    incfile(i)=''
  END DO
  infid(1)=fid
  incfile(1)='-'

  !     read the data
  CALL log_insane('reading conf file from unit '//str(fid))
  DO WHILE (iinc > 0)
  !      after reading the main config process included files
    IF (iinc > 1) THEN
      IOSTAT=0
      dumstring=''
      IF (len_trim(parmdir) > 0) THEN
        dumstring = trim(parmdir)//'/'//trim(incfile(iinc))
      END IF
      OPEN(infid(iinc),FILE=dumstring, STATUS='old', IOSTAT=IOSTAT)
      IF (IOSTAT /= 0) THEN
        CALL log_critical('include file not found: '//trim(dumstring))
      ELSE
        CALL log_verbose(' including file '//trim(dumstring))
      END IF
    END IF

  !      process the input
    IOSTAT=0
    DO WHILE (IOSTAT == 0)
      READ (infid(iinc),'(a)',IOSTAT=IOSTAT) line
      CALL log_insane('reading line: '//line(1:60)//'...')
      IF (IOSTAT == 0) THEN

  !     only process non-empty lines
        IF (len_trim(line) > 0) THEN
  !       add line to buffer
          buffer=trim(buffer)//trim(line)//newline
          CALL log_insane('corrent buffer length: '//str(len_trim(buffer)))
        END IF

  !     remember includes and where the are stored
        dumstring=trim(line)
        IF ( upcase(dumstring(1:7))=='INCLUDE' ) THEN
          IF (iinc >= 2) THEN
            CALL log_critical ('ERROR: includes are not allowed '//  &
                'in included files: '//trim(incfile(iinc)) )
          ELSE
            ! get filename from the portion of the line behind 'include'
            dumstring=dumstring(8:)
            ! bail out if there is nothing
            IF (len_trim(dumstring)>0) THEN
              iinc=iinc+1
              ! skip leading whitespace and '='
              DO WHILE ((dumstring(1:1)=='=' &
                     .OR.dumstring(1:1)==' ' &
                     .OR.dumstring(1:1)=='\t') &
                     .AND.len_trim(dumstring)>1)
                dumstring=dumstring(2:)
              ENDDO
              incfile(iinc) = trim(dumstring)
              CALL get_lun(infid(iinc))
  !            write (*,*) 'info: including :',trim(incfile(iinc))
              EXIT
            ENDIF
          END IF
        ENDIF
      ELSE
        CLOSE(infid(iinc))
        CALL log_verbose(' end of include '//trim(incfile(iinc)))
        iinc=iinc-1
      END IF
    END DO
  END DO

  END SUBROUTINE file2buf

!  !----------------------------------------------------------------------
!  SUBROUTINE getcalconfig(calfile,path,prefix,calpar,calval)
!  use ec_nan
!  IMPLICIT NONE
!  CHARACTER (LEN=*),intent(in) :: calfile,path
!  CHARACTER (LEN=*),intent(in):: prefix
!  CHARACTER (LEN=*),intent(in):: calpar
!  REAL, intent(out)           :: calval
!  CHARACTER (LEN=1024)        :: iline,inam,filename
!  CHARACTER (LEN=512)         :: string
!  CHARACTER (LEN=32)          :: token,pattern
!  INTEGER :: iconf,IOSTAT,iotmp
!  REAL :: value
!  calval=nan
!  ! read from command buffer (if filename empty) or file
!  IF (calfile /= '-') THEN
!    filename=trim(path)//'/'//trim(calfile)
!    OPEN (calfid,FILE=trim(filename),STATUS='old',IOSTAT=IOSTAT)
!  ! if found use file else use defaults
!    IF (IOSTAT == 0) THEN
!      CALL log_debug('using calibration file '//trim(calfile))
!      DO WHILE (IOSTAT == 0)
!        READ (calfid,'(a)',IOSTAT=IOSTAT) iline
!  ! ignore comment lines and EOF
!        IF (IOSTAT == 0.AND.INDEX(iline,'!') /= 1) THEN
!  ! strip appended comments
!          IF (INDEX(iline,'!') > 1) iline=iline(1:INDEX(iline,'!')-1)
!          DO WHILE (iline(1:1) == ' '.AND.len_trim(iline) > 1)
!            iline=iline(2:len_trim(iline))
!          END DO
!          IF (len_trim(iline) > 0  &
!                .AND. INDEX(iline,' ') < len_trim(iline)) THEN
!            inam=iline((INDEX(trim(iline),' ',.true.)+1) :len_trim(iline))
!            READ (iline(1:(INDEX(iline,' ')-1)),*) value
!  !               print *,index(trim(iline),' ',.true.)+1,len_trim(iline)
!  !      &               ,trim(inam),value
!            IF (trim(inam) == trim(calpar)) THEN
!              calval=value
!            END IF
!          END IF
!        END IF
!      END DO
!    END IF
!    CLOSE(calfid)
!  ! read from command buffer
!  ELSE
!    DO iconf=1,nconf
!      token=upcase(conftok(iconf))
!      pattern=upcase(trim(prefix)//trim(calpar))
!      string=trim(confval(iconf))
!      IF (trim(token) == trim(pattern)) THEN
!        READ (string,*,IOSTAT=iotmp) value
!        IF (iotmp == 0) THEN
!          calval=value
!        ELSE
!          CALL log_error('failed to convert '//  &
!              'calibration value "'//trim(token)// &
!              '" :"'//trim(string)//'"')
!        END IF
!      END IF
!    END DO
!  END IF
!  IF (isnan(calval)) THEN
!    CALL log_warning('calibration value "'//trim(calpar)//  &
!        '" not found in '//trim(calfile) )
!  END IF
!  END SUBROUTINE getcalconfig

!----------------------------------------------------------------------
SUBROUTINE fast_columns (fccfile,path,prefix)

  !     parse csi2ncdf fomat description

  IMPLICIT NONE
  CHARACTER (LEN=*) :: fccfile,path,prefix
  CHARACTER (LEN=1024) :: iline,filename
  CHARACTER (LEN=32) :: token,tmpstr
  CHARACTER (LEN=32) :: vn,vu
  INTEGER  :: vc,ic,iv,il,ii,iu
  ! reset columns and open file
  col_f=-1
  ! select source: buffer or file
  IF (fccfile == '-') THEN
    CALL log_verbose('reading fast data format from command buffer')
    DO iconf=1,nconf
      token=upcase(trim(conftok(iconf)))
  ! inore other prefixes
      IF (INDEX(token,trim(upcase(prefix))) == 1) THEN
        token=token(len_trim(prefix)+1:)
        iotmp=1
        IF      (trim(token) == upcase('U_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(ux)
        ELSE IF (trim(token) == upcase('V_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(uy)
        ELSE IF (trim(token) == upcase('W_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(uz)
        ELSE IF (trim(token) == upcase('CO2_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(co2)
        ELSE IF (trim(token) == upcase('Humidity_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(h2o)
        ELSE IF (trim(token) == upcase('Tsonic_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(ts)
        ELSE IF (trim(token) == upcase('Press_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(pres)
        ELSE IF (trim(token) == upcase('diag_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(diag_csat)
        ELSE IF (trim(token) == upcase('agc_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_f(diag_irga)
        ELSE
          CALL log_warning('unkown token '//trim(conftok(iconf)))
        END IF
        IF (iotmp /= 0) THEN
          CALL log_error('non-numeric value assigned to '//  &
              trim(token)//': '//trim(confval(iconf)))
          STOP
        END IF
      END IF
    END DO
  ! selcted source: file
  ELSE
    filename=trim(path)//'/'//trim(fccfile)
    OPEN (fccfid,FILE=filename,STATUS='old',IOSTAT=IOSTAT)
  ! if found use file else use defaults
    IF (IOSTAT == 0) THEN
      CALL log_verbose('using fast data format file '//trim(fccfile))
      DO WHILE (IOSTAT == 0)
        READ (fccfid,'(a)',IOSTAT=IOSTAT) iline
  ! ignore empty lines
        IF (iline == ''.OR.IOSTAT < 0) cycle
  ! remove double spaces
        DO WHILE (INDEX(trim(iline),'  ') > 0)
          iline(INDEX(trim(iline),'  '):len_trim(iline))  &
              =iline(INDEX(trim(iline),'  ')+1:len_trim(iline))//'<'
        END DO
  ! remove spaces next to "="
        DO WHILE (INDEX(trim(iline),'= ') > 0)
          iline(INDEX(trim(iline),'= ')+1:len_trim(iline))  &
              =iline(INDEX(trim(iline),'= ')+2:len_trim(iline))//' '
        END DO
        DO WHILE (INDEX(trim(iline),' =') > 0)
          iline(INDEX(trim(iline),' ='):len_trim(iline))  &
              =iline(INDEX(trim(iline),' =')+1:len_trim(iline))//' '
        END DO
        iline=trim(iline)//' EOL'
  !           CALL log_info(trim(iline))
  ! read data from linea
        ic=INDEX(iline,'col_num=')
        iv=INDEX(iline,'var_name=')
        iu=INDEX(iline,'units=')
        IF (MIN(ic,iv,iu) == 0) cycle
        il=len_trim(iline)
  !           CALL log_info(iline(ic+8:ic-1+index(iline(ic:il),' ')),'->')
  !      &           ,iline(iv+9:iv-1+index(iline(iv:il),' '))
        READ (iline(ic+8:ic-1+INDEX(iline(ic:il),' ')),*)     vc
        READ (iline(iv+9:iv-1+INDEX(iline(iv:il),' ')),'(a)') vn
        READ (iline(iu+6:iu-1+INDEX(iline(iu:il),' ')),'(a)') vu
  ! remove quotes
        DO WHILE (INDEX(vn,'"') > 0)
          vn(INDEX(trim(vn),'"'):len_trim(vn))  &
              =vn(INDEX(trim(vn),'"')+1:len_trim(vn))//' '
        END DO
        DO WHILE (INDEX(vu,'"') > 0)
          vu(INDEX(trim(vu),'"'):len_trim(vu))  &
              =vu(INDEX(trim(vu),'"')+1:len_trim(vu))//' '
        END DO
  ! find columns
        DO ii=1,9
          IF (trim(vn) == trim(varnamf(ii))) THEN
            col_f(ii)=vc-3  ! for compatibilty with csi2ncdf !!
          END IF
        END DO
      END DO
    ELSE
      CALL log_error('ERROR: opening fast data column file'//trim(filename))
      STOP
    END IF
  END IF
  CALL log_debug('fast column order:')
  DO ii=1,9
    CALL log_debug(istr(col_f(ii))//' -> '//trim(varnamf(ii)))
  END DO
  !       CALL log_debug(col_f)
  CLOSE(fccfid)
END SUBROUTINE
!----------------------------------------------------------------------
SUBROUTINE slow_columns (sccfile,path,prefix)

  !     parse csi2ncdf fomat description

  IMPLICIT NONE
  CHARACTER (LEN=*) :: sccfile,path,prefix
  CHARACTER (LEN=1024) :: iline,filename
  CHARACTER (LEN=32) :: vn,vu
  INTEGER  :: vc,ic,iv,il,ii,iu
  ! reset columns
  col_s=-1
  ! select source: buffer or file
  IF (sccfile == '-') THEN
    CALL log_verbose('reading slow data format from command buffer')
    DO iconf=1,nconf
      token=upcase(trim(conftok(iconf)))
  ! inore other prefixes
      IF (INDEX(token,trim(upcase(prefix))) == 1) THEN
        token=token(len_trim(prefix)+1:)
        iotmp=1
        IF (trim(token) == upcase('Tref_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_s(stc)
        ELSE IF (trim(token) == upcase('RelHum_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_s(srh)
        ELSE IF (trim(token) == upcase('Pref_col')) THEN
          READ(confval(iconf),*,IOSTAT=iotmp) col_s(spp)
        ELSE
          CALL log_warning('unkown token '//trim(conftok(iconf)))
        END IF
        IF (iotmp /= 0) THEN
          CALL log_error('in numeric value assigned to '//  &
              trim(token)//': '//trim(confval(iconf)))
          STOP
        END IF
      END IF
    END DO
  ! selcted source: file
  ELSE
    filename=trim(path)//'/'//trim(sccfile)
    OPEN (sccfid,FILE=trim(filename),STATUS='old',IOSTAT=IOSTAT)
  ! if found use file else use defaults
    IF (IOSTAT == 0) THEN
      CALL log_verbose('using slow data conf file '//trim(sccfile))
      DO WHILE (IOSTAT == 0)
        READ (sccfid,'(a)',IOSTAT=IOSTAT) iline
  ! remove double spaces
        DO WHILE (INDEX(trim(iline),'  ') > 0)
          iline(INDEX(trim(iline),'  '):len_trim(iline))  &
              =iline(INDEX(trim(iline),'  ')+1:len_trim(iline))//'<'
        END DO
  ! remove spaces next to "="
        DO WHILE (INDEX(trim(iline),'= ') > 0)
          iline(INDEX(trim(iline),'= ')+1:len_trim(iline))  &
              =iline(INDEX(trim(iline),'= ')+2:len_trim(iline))//' '
        END DO
        DO WHILE (INDEX(trim(iline),' =') > 0)
          iline(INDEX(trim(iline),' ='):len_trim(iline))  &
              =iline(INDEX(trim(iline),' =')+1:len_trim(iline))//' '
        END DO
        iline=trim(iline)//' EOL'
  !           CALL log_debug(trim(iline))
  ! read data from linea
        ic=INDEX(iline,'col_num=')
        iv=INDEX(iline,'var_name=')
        iu=INDEX(iline,'units=')
        IF (MIN(ic,iv,iu) == 0) cycle
        il=len_trim(iline)
        READ (iline(ic+8:ic-1+INDEX(iline(ic:il),' ')),*)     vc
        READ (iline(iv+9:iv-1+INDEX(iline(iv:il),' ')),'(a)') vn
        READ (iline(iu+6:iu-1+INDEX(iline(iu:il),' ')),'(a)') vu
  ! remove quotes
        DO WHILE (INDEX(vn,'"') > 0)
          vn(INDEX(trim(vn),'"'):len_trim(vn))  &
              =vn(INDEX(trim(vn),'"')+1:len_trim(vn))//' '
        END DO
        DO WHILE (INDEX(vu,'"') > 0)
          vu(INDEX(trim(vu),'"'):len_trim(vu))  &
              =vu(INDEX(trim(vu),'"')+1:len_trim(vu))//' '
        END DO
  ! find columns
        DO ii=1,3
          IF (trim(vn) == trim(varnams(ii))) THEN
            col_s(ii)=vc-3  ! for compatibilty with csi2ncdf !!
            CALL log_debug(istr(col_s(ii))//' -> '//trim(varnams(ii)))
          END IF
        END DO
      END DO
    ELSE
      CALL log_error('ERROR: opening slow data column file'//trim(filename))
      STOP
    END IF
  END IF
  CALL log_debug('slow column order:')
  DO ii=1,3
    CALL log_debug(istr(col_s(ii))//' -> '//trim(varnams(ii)))
  END DO
  !       CALL log_debug(col_s)
  CLOSE(sccfid)
END SUBROUTINE

END module ec_config
