"""lavender: boot-arg gltcflush=1 - every glFlush eagl makes (and CoreAnimation's own) pushes Mesa's threaded-context queue to the kernel (eagl.c).

DIAGNOSTIC / MITIGATION for FD_TC=1 (white quads + black flashes on key presses, seen with glmemo=0 too).

freedreno-texbarrier.patch turns Mesa's glFlush asynchronous whenever FD_TC=1 (_mesa_flush: async = ... || lv_tc). The only
place that then runs the queue to its end is frame_end() (OSMesaFlushSync). But eagl itself uses glFlush inside the frame as an
ORDERING point (patch_order.py: a draw that samples an IOSurface drawn into through another texture; frame_end(): after each
GPU copy into the scanout surface; my_glFlush: the call CoreAnimation makes). With TC those only queue. With gltcflush=1 each of
them is followed by OSMesaFlushSync() (queue run to its end, GPU not waited for) - what glFlush did before FD_TC (and what stock
Mesa does for externally shared images).

usage: python patch_tcflush.py EAGL_C   (after patch_hwastc.py, last in the eagl chain)
"""
import sys

path = sys.argv[1]
s = open(path, newline='').read()


def sub(old, new, count=1):
    global s
    assert s.count(old) == count, (old[:70], s.count(old))
    s = s.replace(old, new)


# the helper, right after lv_flush_sync() (patch_tc.py)
sub('''static void frame_functions(struct eagl *e);
static bool who_put_off(struct image *image);''', '''static int tc_flush_sync;               /* lavender: boot-arg gltcflush=1 (patch_tcflush.py) */

/* glFlush; with gltcflush=1 and FD_TC=1 the threaded context's queue is run to its end too */
static void
lv_gl_flush(void)
{
	glFlush();
	if (tc_flush_sync) {
		(void)lv_flush_sync();
	}
}

static void frame_functions(struct eagl *e);
static bool who_put_off(struct image *image);''')

# frame_end(): after each GPU copy into a scanout surface
sub('''			in_place++;
			glFlush();                              /* (also after a glFinish: the copy is new since) */''',
    '''			in_place++;
			lv_gl_flush();                          /* (also after a glFinish: the copy is new since) */''')

# patch_order.py: ordering flushes
sub('''	if (flush) {
		glFlush();
		order_flushes++;''', '''	if (flush) {
		lv_gl_flush();
		order_flushes++;''')
sub('''				glFlush();      /* (too many to follow: everything written out) */''',
    '''				lv_gl_flush();  /* (too many to follow: everything written out) */''')

# CoreAnimation's glFlush
sub('''	began = now_us();
	glFlush();
	e->flushing += now_us() - began;''', '''	began = now_us();
	lv_gl_flush();
	e->flushing += now_us() - began;''')

# boot-arg
sub('''		order_draws = strstr(arguments, "glorder=0") == NULL;
''', '''		order_draws = strstr(arguments, "glorder=0") == NULL;
		tc_flush_sync = strstr(arguments, "gltcflush=0") == NULL;       /* lavender: patch_tcflush.py */
		if (tc_flush_sync) {
			say("redwood-gl: gltcflush=1: every glFlush runs Mesa's threaded-context queue to its end\\n");
		}
''')
open(path, 'w', newline='\n').write(s)
print('ok')
