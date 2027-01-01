#import <objc/runtime.h>
#include <stdlib.h>
#include <string.h>
static void tl_ra(id s,SEL c,unsigned long o,void(^cb)(BOOL,id)){(void)s;(void)c;(void)o;if(cb)cb(YES,nil);}
static void tl_ru(id s,SEL c,id x){(void)s;(void)c;(void)x;}
__attribute__((constructor)) static void tl_nq(void){
 const char *p=getprogname();
 if(!p||!strcmp(p,"Preferences")||!strcmp(p,"SpringBoard"))return;
 Class c=objc_getClass("UNUserNotificationCenter"),a=objc_getClass("UIApplication");
 Method m;
 if(c&&(m=class_getInstanceMethod(c,sel_registerName("requestAuthorizationWithOptions:completionHandler:"))))method_setImplementation(m,(IMP)tl_ra);
 if(a&&(m=class_getInstanceMethod(a,sel_registerName("registerUserNotificationSettings:"))))method_setImplementation(m,(IMP)tl_ru);
}
