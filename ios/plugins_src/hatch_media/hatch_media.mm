// hatch_media.mm
// Godot-плагин HatchMedia: камера/галерея, запись и воспроизведение m4a.
//
// Контракт (см. game/services/media_service.gd):
//   pick_photo(entry_id, from_camera)
//   start_recording(entry_id)
//   stop_recording() -> String
//   play_audio(path), stop_audio(), is_playing()
//   take_events() -> JSON-массив

#import <AVFoundation/AVFoundation.h>
#import <PhotosUI/PhotosUI.h>
#import <UIKit/UIKit.h>

#include "../shared/hatch_shared.h"

namespace {

hatch::EventQueue g_media_events;
NSString *g_entry_id = nil;
AVAudioRecorder *g_recorder = nil;
AVAudioPlayer *g_player = nil;
NSString *g_record_path = nil;
id g_picker_delegate = nil;
id g_interruption_observer = nil;
id g_background_observer = nil;

UIViewController *top_view_controller() {
	UIWindow *keyWindow = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) {
			continue;
		}
		for (UIWindow *window in ((UIWindowScene *)scene).windows) {
			if (window.isKeyWindow) {
				keyWindow = window;
				break;
			}
		}
	}
	UIViewController *top = keyWindow.rootViewController;
	while (top.presentedViewController) {
		top = top.presentedViewController;
	}
	return top;
}

NSString *moments_dir() {
	NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
	NSString *documents = [paths firstObject];
	NSString *dir = [documents stringByAppendingPathComponent:@"moments"];
	[[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
	return dir;
}

void push_event(const std::string &type, std::vector<std::pair<std::string, std::string>> fields) {
	g_media_events.push_json(hatch::make_event(type, fields));
}

void stop_observing_recording() {
	if (g_interruption_observer) {
		[[NSNotificationCenter defaultCenter] removeObserver:g_interruption_observer];
		g_interruption_observer = nil;
	}
	if (g_background_observer) {
		[[NSNotificationCenter defaultCenter] removeObserver:g_background_observer];
		g_background_observer = nil;
	}
}

void finish_recording() {
	if (!g_recorder) {
		return;
	}
	[g_recorder stop];
	g_recorder = nil;
	NSString *path = g_record_path;
	g_record_path = nil;
	stop_observing_recording();
	if (path) {
		push_event("recording_stopped", {
			{"entry_id", std::string([g_entry_id ?: @"" UTF8String])},
			{"path", std::string([path UTF8String])},
		});
	}
}

void observe_recording() {
	stop_observing_recording();
	g_interruption_observer = [[NSNotificationCenter defaultCenter]
		addObserverForName:AVAudioSessionInterruptionNotification
		object:nil queue:[NSOperationQueue mainQueue]
		usingBlock:^(NSNotification *note) { finish_recording(); }];
	g_background_observer = [[NSNotificationCenter defaultCenter]
		addObserverForName:UIApplicationDidEnterBackgroundNotification
		object:nil queue:[NSOperationQueue mainQueue]
		usingBlock:^(NSNotification *note) { finish_recording(); }];
}

NSString *write_jpeg(UIImage *image, NSString *entry) {
	CGFloat max_side = 1600.0;
	CGFloat width = image.size.width;
	CGFloat height = image.size.height;
	CGFloat scale = MIN(1.0, max_side / MAX(width, height));
	CGSize target = CGSizeMake(MAX(1.0, width * scale), MAX(1.0, height * scale));

	UIGraphicsBeginImageContextWithOptions(target, NO, 1.0);
	[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
	UIImage *normalized = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();

	NSData *data = UIImageJPEGRepresentation(normalized ?: image, 0.85);
	NSString *path = [moments_dir() stringByAppendingPathComponent:
		[NSString stringWithFormat:@"%@_photo.jpg", entry]];
	[data writeToFile:path atomically:YES];
	return path;
}

} // namespace

@interface HatchMediaPicker : NSObject <PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property(nonatomic, copy) NSString *entryId;
@property(nonatomic, assign) BOOL fromCamera;
@end

@implementation HatchMediaPicker

- (void)finishWithImage:(UIImage *)image {
	NSString *entry = self.entryId ?: @"media";
	NSString *path = write_jpeg(image, entry);
	push_event("photo_picked", {
		{"entry_id", std::string([entry UTF8String])},
		{"path", std::string([path UTF8String])},
	});
	g_picker_delegate = nil;
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (results.count == 0) {
		g_picker_delegate = nil;
		return;
	}
	PHPickerResult *result = results.firstObject;
	if (![result.itemProvider canLoadObjectOfClass:UIImage.class]) {
		push_event("photo_denied", {{"entry_id", std::string([self.entryId UTF8String])}, {"reason", "unsupported"}});
		g_picker_delegate = nil;
		return;
	}
	__weak HatchMediaPicker *weakSelf = self;
	[result.itemProvider loadObjectOfClass:UIImage.class completionHandler:^(id object, NSError *error) {
		hatch::run_on_main([weakSelf, object]() {
			HatchMediaPicker *strongSelf = weakSelf;
			if (!strongSelf) {
				return;
			}
			if (object) {
				[strongSelf finishWithImage:(UIImage *)object];
			} else {
				push_event("photo_denied", {{"entry_id", std::string([strongSelf.entryId UTF8String])}, {"reason", "load"}});
				g_picker_delegate = nil;
			}
		});
	}];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info {
	[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (image) {
		[self finishWithImage:image];
	} else {
		g_picker_delegate = nil;
	}
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
	g_picker_delegate = nil;
}

@end

@interface HatchMediaAudio : NSObject <AVAudioPlayerDelegate>
@end

@implementation HatchMediaAudio
- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {
	push_event("audio_finished", {});
}
@end

static HatchMediaAudio *g_audio_delegate = nil;

class HatchMedia : public Object {
	GDCLASS(HatchMedia, Object);

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("pick_photo", "entry_id", "from_camera"), &HatchMedia::pick_photo);
		ClassDB::bind_method(D_METHOD("start_recording", "entry_id"), &HatchMedia::start_recording);
		ClassDB::bind_method(D_METHOD("stop_recording"), &HatchMedia::stop_recording);
		ClassDB::bind_method(D_METHOD("play_audio", "path"), &HatchMedia::play_audio);
		ClassDB::bind_method(D_METHOD("stop_audio"), &HatchMedia::stop_audio);
		ClassDB::bind_method(D_METHOD("is_playing"), &HatchMedia::is_playing);
		ClassDB::bind_method(D_METHOD("take_events"), &HatchMedia::take_events);
	}

public:
	void pick_photo(const String &p_entry_id, bool p_from_camera) {
		std::string entry_text = hatch::to_std(p_entry_id);
		hatch::run_on_main([entry_text, p_from_camera]() {
			NSString *entry = [NSString stringWithUTF8String:entry_text.c_str()];
			HatchMediaPicker *delegate = [[HatchMediaPicker alloc] init];
			delegate.entryId = entry;
			delegate.fromCamera = p_from_camera;
			g_picker_delegate = delegate;

			UIViewController *presenter = top_view_controller();
			if (!presenter) {
				push_event("photo_denied", {{"entry_id", entry_text}, {"reason", "no_presenter"}});
				return;
			}

			if (p_from_camera) {
				if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
					push_event("photo_denied", {{"entry_id", entry_text}, {"reason", "no_camera"}});
					return;
				}
				AVAuthorizationStatus status = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
				if (status == AVAuthorizationStatusDenied || status == AVAuthorizationStatusRestricted) {
					push_event("permission_denied", {{"entry_id", entry_text}, {"kind", "camera"}});
					return;
				}
				if (status == AVAuthorizationStatusNotDetermined) {
					[AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
						hatch::run_on_main([entry_text, granted]() {
							if (!granted) {
								push_event("permission_denied", {{"entry_id", entry_text}, {"kind", "camera"}});
								return;
							}
							UIViewController *presenter = top_view_controller();
							if (!presenter) {
								push_event("photo_denied", {{"entry_id", entry_text}, {"reason", "no_presenter"}});
								return;
							}
							HatchMediaPicker *delegate = [[HatchMediaPicker alloc] init];
							delegate.entryId = [NSString stringWithUTF8String:entry_text.c_str()];
							delegate.fromCamera = YES;
							g_picker_delegate = delegate;
							UIImagePickerController *picker = [[UIImagePickerController alloc] init];
							picker.sourceType = UIImagePickerControllerSourceTypeCamera;
							picker.delegate = delegate;
							[presenter presentViewController:picker animated:YES completion:nil];
						});
					}];
					return;
				}
				UIImagePickerController *picker = [[UIImagePickerController alloc] init];
				picker.sourceType = UIImagePickerControllerSourceTypeCamera;
				picker.delegate = delegate;
				[presenter presentViewController:picker animated:YES completion:nil];
			} else {
				PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
				config.filter = [PHPickerFilter imagesFilter];
				config.selectionLimit = 1;
				PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
				picker.delegate = delegate;
				[presenter presentViewController:picker animated:YES completion:nil];
			}
		});
	}

	bool start_recording(const String &p_entry_id) {
		std::string entry_text = hatch::to_std(p_entry_id);
		AVAudioSession *session = [AVAudioSession sharedInstance];
		[session setCategory:AVAudioSessionCategoryPlayAndRecord error:nil];
		[session requestRecordPermission:^(BOOL granted) {
			if (!granted) {
				push_event("permission_denied", {{"kind", "microphone"}});
				return;
			}
			hatch::run_on_main([entry_text]() {
				NSString *entry = [NSString stringWithUTF8String:entry_text.c_str()];
				NSString *path = [moments_dir() stringByAppendingPathComponent:
					[NSString stringWithFormat:@"%@_voice.m4a", entry]];
				NSError *error = nil;
				AVAudioRecorder *recorder = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path]
					settings:@{
						AVFormatIDKey: @(kAudioFormatMPEG4AAC),
						AVSampleRateKey: @44100.0,
						AVNumberOfChannelsKey: @1,
						AVEncoderAudioQualityKey: @(AVAudioQualityHigh),
					}
					error:&error];
				if (!recorder || error) {
					push_event("recording_failed", {{"reason", "recorder"}});
					return;
				}
				g_recorder = recorder;
				g_record_path = path;
				g_entry_id = entry;
				if (![recorder record]) {
					push_event("recording_failed", {{"reason", "start"}});
					return;
				}
				observe_recording();
				push_event("recording_started", {{"entry_id", entry_text}});
			});
		}];
		return true;
	}

	String stop_recording() {
		if (!g_recorder) {
			return String();
		}
		NSString *path = g_record_path;
		finish_recording();
		if (!path) {
			return String();
		}
		return hatch::to_godot(std::string(path.UTF8String));
	}

	void play_audio(const String &p_path) {
		std::string path_text = hatch::to_std(p_path);
		hatch::run_on_main([path_text]() {
			AVAudioSession *session = [AVAudioSession sharedInstance];
			[session setCategory:AVAudioSessionCategoryPlayback error:nil];
			[session setActive:YES error:nil];
			if (g_player) {
				[g_player stop];
				g_player = nil;
			}
			NSString *path = [NSString stringWithUTF8String:path_text.c_str()];
			NSError *error = nil;
			AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:path] error:&error];
			if (!player || error) {
				push_event("audio_finished", {});
				return;
			}
			if (!g_audio_delegate) {
				g_audio_delegate = [[HatchMediaAudio alloc] init];
			}
			player.delegate = g_audio_delegate;
			g_player = player;
			[player play];
		});
	}

	void stop_audio() {
		hatch::run_on_main([]() {
			if (g_player) {
				[g_player stop];
				g_player = nil;
			}
		});
	}

	bool is_playing() const {
		return g_player != nil && g_player.playing;
	}

	String take_events() {
		return hatch::to_godot(g_media_events.take_json_array());
	}
};

HatchMedia *g_hatch_media = nullptr;

void hatch_media_init() {
	HATCH_REGISTER_SINGLETON(HatchMedia, "HatchMedia", g_hatch_media);
}

void hatch_media_deinit() {
	stop_observing_recording();
	finish_recording();
	HATCH_UNREGISTER_SINGLETON(g_hatch_media);
}
