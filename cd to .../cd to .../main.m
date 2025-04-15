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
            
            // Check if Kitty is already running
            NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
            NSArray *runningApps = [workspace runningApplications];
            BOOL kittyIsRunning = NO;
            
            for (NSRunningApplication *app in runningApps) {
                if ([[app bundleIdentifier] isEqualToString:@"net.kovidgoyal.kitty"]) {
                    kittyIsRunning = YES;
                    break;
                }
            }
            
            // Create and execute the appropriate command
            NSTask *task = [[NSTask alloc] init];
            NSMutableArray *arguments = [NSMutableArray array];
            
            // Launch a new Kitty instance
            [task setLaunchPath:@"/usr/local/bin/kitty"];
            [arguments addObject:path];

            /* if (kittyIsRunning) {
                // If Kitty is running, create a new window/tab in the existing instance
                [task setLaunchPath:@"/usr/local/bin/kitty"];
                [arguments addObjectsFromArray:@[@"@", @"launch", @"--cwd", path]];
            } else {
                // Launch a new Kitty instance
                [task setLaunchPath:@"/usr/local/bin/kitty"];
                [arguments addObject:path];
            } */
            
            [task setArguments:arguments];
            
            NSPipe *pipe = [NSPipe pipe];
            [task setStandardOutput:pipe];
            [task setStandardError:pipe];
            
            @try {
                [task launch];
                
                // If needed, activate Kitty
                [workspace launchAppWithBundleIdentifier:@"net.kovidgoyal.kitty"
                                                 options:NSWorkspaceLaunchDefault
                          additionalEventParamDescriptor:nil
                                        launchIdentifier:nil];
            } @catch (NSException *exception) {
                NSLog(@"Failed to launch Kitty: %@", exception);
                
                // Show an alert if Kitty is not found
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:@"Could not launch Kitty terminal"];
                [alert setInformativeText:@"Make sure Kitty is installed and available at /usr/local/bin/kitty"];
                [alert addButtonWithTitle:@"OK"];
                [alert runModal];
            }
        }
    }
    
    return 0;
}
