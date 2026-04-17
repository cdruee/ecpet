PROGRAM test

CHARACTER(LEN=:),ALLOCATABLE :: b
CHARACTER(LEN=:),ALLOCATABLE :: c(:)
b="Brahms"
PRINT *, b, LEN(b)
b="Schuhmann"
PRINT *, b, LEN(b)

c=(/"Bering","Behring","bärig"/)

END PROGRAM test
