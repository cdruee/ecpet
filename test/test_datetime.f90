PROGRAM TESTDATETIME

use ec_datetime

IMPLICIT NONE
INTEGER(KIND=8) :: now,long,q
INTEGER :: arr(7),w
CHARACTER(LEN=22) :: str
CHARACTER(LEN=3) :: wd(0:6)

wd=(/'Mon','Tue','Wed','Thu','Fri','Sat','Sun'/)


now=time8()*1000_8

str=timestr(now)
WRITE(*,*) 'time string (now):  ',timestr(now)

arr=time2arr(now)
WRITE(*,*) 'array values:       ',arr

! new

long=str2time(str)
WRITE(*,*) 'time from string:   ',timestr(long),' (',long,')'

long=arr2time(arr(1),arr(2),arr(3),arr(4),arr(5),arr(6),arr(7))
WRITE(*,*) 'time from array:    ',timestr(long),' (',long,')'

q=daystart(now)
WRITE(*,*) 'daystart:           ',timestr(q)

q=nextweek(now)
WRITE(*,*) 'next week start:    ',timestr(q)

w=weekday(now)
WRITE(*,*) 'weekday:            ',w,'(',wd(w),')'

WRITE(*,*) 'day of year:        ',doy(arr(1),arr(2),arr(3))


long=arr2difftime(0,0,0,0,0,1,0)
WRITE(*,*) 'now + 1sec:         ',timestr(long+now),' ( +',long,')'
long=arr2difftime(0,0,0,0,1,0,0)
WRITE(*,*) 'now + 1min:         ',timestr(long+now),' ( +',long,')'
long=arr2difftime(0,0,0,1,0,0,0)
WRITE(*,*) 'now + 1hr:          ',timestr(long+now),' ( +',long,')'
long=arr2difftime(0,0,1,0,0,0,0)
WRITE(*,*) 'now + 1day:         ',timestr(long+now),' ( +',long,')'
long=arr2difftime(0,0,7,0,0,0,0)
WRITE(*,*) 'now + 1week:        ',timestr(long+now),' ( +',long,')'





END PROGRAM
