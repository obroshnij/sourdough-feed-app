#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Network/Network.h>
// Planted for LINT-NET: NSURLSession named in a comment doesn't count.
/* nw_connection_create in a block comment
   doesn't count either */
static void phone_home() {
	NSURLSession *s = [NSURLSession sharedSession];
	(void)s;
}
