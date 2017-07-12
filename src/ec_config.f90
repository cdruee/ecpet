!----------------------------------------------------------------------
module ec_config
!----------------------------------------------------------------------
  USE ec_common
  IMPLICIT NONE


!----------------------------------------------------------------------
  CONTAINS
!----------------------------------------------------------------------


!  !----------------------------------------------------------------------
!  SUBROUTINE mergeconf(nc,ctok,cval,nd,dtok,dval)
!  !----------------------------------------------------------------------
!  !     fill configuration routine to read configutaion into buffer array
!  !     inout:nc (# configration statements) : int
!  !           ctok (configuration tokens)    : char*(*)
!  !           cval (config value strings)    : char*(*)
!  !     in:   nd (# default config statemts) : int
!  !           dtok (default conf tokens)    : char*(*)
!  !           dval (default conf strings)    : char*(*)
!    IMPLICIT NONE
!    INTEGER, INTENT(INOUT)                :: nc
!    CHARACTER (LEN=lentok), INTENT(INOUT) :: ctok(mconf)
!    CHARACTER (LEN=lenval), INTENT(INOUT) :: cval(mconf)
!    INTEGER, INTENT(IN)                   :: nd
!    CHARACTER (LEN=lentok), INTENT(INOUT) :: dtok(mconf)
!    CHARACTER (LEN=lenval), INTENT(INOUT) :: dval(mconf)

!    INTEGER i,n

!    ! make sure that the current configuration contains only
!    ! legal tokens, i.e. tokens that occur in the default config
!    !
!    DO i=1,nc
!      IF (inarr(nd,dtok(1:nd),ctok(i),.FALSE.)==0) THEN
!        CALL log_critical('unknown configuration token: '//trim(ctok(i)))
!      ELSE
!        CALL log_insane('verified configuration token: '//trim(ctok(i)))
!      END IF
!    END DO

!    ! fill missing tokens in current configuration from default config
!    !
!    n=nc
!    DO i=1,nd
!      IF (inarr(nc,ctok(1:nc),dtok(i),.FALSE.)==0) THEN
!        ! this token must be added to current config
!        nc=nc+1
!        ctok(nc)=dtok(i)
!        cval(nc)=dval(i)
!        CALL log_insane(ctok(i)//' from default')
!      ELSE
!        CALL log_insane(ctok(i)//' from config file')
!      END IF
!    END DO

!    IF (nd/=nc) THEN
!      CALL log_critical('different number of tokens in current/default config')
!    END IF

!    CALL log_debug(str(n)//' of '//str(nc)//' config tokens given in config files')

!  END SUBROUTINE mergeconf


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


END module ec_config
