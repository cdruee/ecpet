! compile:
! gfortran -c -fbounds-check -g -fno-range-check  ec_nan.f90
!****************************************************************
       module ec_nan
       implicit none
       real,parameter::nan=z'7f800001'
       real,parameter::plus_inf=z'7f800000'
       real,parameter::minus_inf=z'ff800000'
!----------------------------------------------------------------------
       contains
!----------------------------------------------------------------------
       function isnan(value) result(mask)
        real,intent(in),dimension(:) ::  value
        logical,dimension(size(value))::mask
        logical,dimension(size(value))::resnan
        where (value.eq.nan)
         resnan=.true.
        elsewhere
         resnan=.false.
        endwhere
        mask=resnan
       end function
!----------------------------------------------------------------------
!* ...
!----------------------------------------------------------------------
       end module ec_nan
!**********************************************************************
