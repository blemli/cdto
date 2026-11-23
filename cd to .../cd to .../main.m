//
//  main.m
//  cd to ...
//
//  Created by James Tuley on 10/9/19.
//  Copyright © 2019 Jay Tuley. All rights reserved.
//  Modified to support Kitty terminal

#import <Cocoa/Cocoa.h>
#import <ScriptingBridge/ScriptingBridge.h>

#import "Finder.h"

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        // Get the selected item or current folder from Finder
        FinderApplication* finder = [SBApplication applicationWithBundleIdentifier:@"com.apple.Finder"];
        
        FinderItem *target = [(NSArray*)[[finder selection] get] firstObject];
        FinderFinderWindow* findWin = [[finder FinderWindows] objectAtLocation:@1];
        findWin = [[finder FinderWindows] objectWithID:[NSNumber numberWithInteger: findWin.id]];
        bool selected = true;
        
        if (target == nil){
            target = [[findWin target] get];
            selected = false;
        }
        
        if ([[target kind] isEqualToString:@"Alias"]){
            target = (FinderItem*)[(FinderAliasFile*)target originalItem];
        }
        
        NSString* fileUrl = [target URL];
        if(fileUrl != nil && ![fileUrl hasSuffix:@"/"] && selected){
            fileUrl = [fileUrl stringByDeletingLastPathComponent];
        }
        
        NSURL* url = [NSURL URLWithString:fileUrl];
        if (url != nil){
            // Convert from URL format to regular path
            NSString* path = [url path];
            
            
            //NSAlert *alert = [[NSAlert alloc] init];
            //[alert setMessageText:@"Got Path"];
            //[alert setInformativeText:path];
            //[alert addButtonWithTitle:@"OK"];
            //[alert runModal];
            
            // Launch kitty via LaunchServices (not as a child process), so kitty is
            // its own "responsible process". Otherwise macOS attributes every
            // privacy prompt from the shell (e.g. 1Password's group container)
            // to this ad-hoc signed app and keeps re-asking.
            NSURL *kittyURL = [[NSWorkspace sharedWorkspace] URLForApplicationWithBundleIdentifier:@"net.kovidgoyal.kitty"];
            if (kittyURL == nil) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:@"Could not launch Kitty terminal"];
                [alert setInformativeText:@"Make sure Kitty is installed."];
                [alert addButtonWithTitle:@"OK"];
                [alert runModal];
                return 1;
            }

            NSWorkspaceOpenConfiguration *cfg = [NSWorkspaceOpenConfiguration configuration];
            cfg.createsNewApplicationInstance = YES;
            cfg.activates = YES;
            cfg.arguments = @[@"--directory", path];

            dispatch_semaphore_t done = dispatch_semaphore_create(0);
            [[NSWorkspace sharedWorkspace] openApplicationAtURL:kittyURL
                                                  configuration:cfg
                                              completionHandler:^(NSRunningApplication *app, NSError *error) {
                if (error) NSLog(@"Failed to launch Kitty: %@", error);
                dispatch_semaphore_signal(done);
            }];
            dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC));
        }
    }
    
    return 0;
}
