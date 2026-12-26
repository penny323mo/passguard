"""engine_fix.py <index.js>: the engine's web glue numbers graphics objects with one counter that never goes back, and fills every table with
empty places up to it. Objects made and dropped every frame therefore make the tables grow for as long as the page is open.
Buffers, vertex arrays and syncs now take the first free number in their own table, as a graphics driver does.
Shaders and programs share their numbers, so they and everything else keep the old way."""
import sys
p = sys.argv[1]; s = open(p).read()
a = 'getNewId:table=>{var ret=GL.counter++;'
b = 'getNewId:table=>{if(table===GL.buffers||table===GL.vaos||table===GL.syncs){var k=table.free||1;while(k<table.length&&table[k])k++;if(k>=table.length){k=1;while(k<table.length&&table[k])k++}while(table.length<k)table.push(null);table.free=k+1;return k}var ret=GL.counter++;'
assert s.count(a) == 1, 'the engine glue has changed: check getNewId again'
open(p, 'w').write(s.replace(a, b)); print('engine glue: numbers are used again')
