// hatch_shared.mm — общие утилиты плагинов.

#include "hatch_shared.h"

#import <Foundation/Foundation.h>

namespace hatch {

bool is_main_thread() {
	return [NSThread isMainThread];
}

void run_on_main(std::function<void()> task) {
	if (is_main_thread()) {
		task();
		return;
	}
	dispatch_async(dispatch_get_main_queue(), ^{
		task();
	});
}

} // namespace hatch
