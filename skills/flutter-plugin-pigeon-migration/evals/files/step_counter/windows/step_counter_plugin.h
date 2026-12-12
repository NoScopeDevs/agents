#ifndef FLUTTER_PLUGIN_STEP_COUNTER_PLUGIN_H_
#define FLUTTER_PLUGIN_STEP_COUNTER_PLUGIN_H_

#include <flutter/event_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

#include "messages.g.h"

namespace step_counter {

class StepCounterPlugin : public flutter::Plugin, public StepCounterApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  StepCounterPlugin();
  virtual ~StepCounterPlugin();

  ErrorOr<bool> IsAvailable() override;
  ErrorOr<int64_t> GetStepsToday() override;

 private:
  std::unique_ptr<flutter::EventChannel<flutter::EncodableValue>> steps_channel_;
  std::unique_ptr<flutter::EventSink<flutter::EncodableValue>> sink_;
};

}  // namespace step_counter

#endif  // FLUTTER_PLUGIN_STEP_COUNTER_PLUGIN_H_
