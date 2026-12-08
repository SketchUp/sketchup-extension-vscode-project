# Copyright 2016-2022 Trimble Inc
# Licensed under the MIT license

require 'sketchup.rb'
require 'extensions.rb'

module SketchupPipes
  unless file_loaded?(__FILE__)
    extension = SketchupExtension.new('SketchUp Pipes', 'sketchup_pipes/main')
    extension.description = 'Create dimensioned pipe runs and fittings with connector snapping.'
    extension.version = '0.1.0'
    extension.copyright = 'Template: Trimble Inc., SketchUp Team (2016-2022); SketchUp Pipes contributors.'
    extension.creator = 'SketchUp Pipes contributors'
    Sketchup.register_extension(extension, true)
    file_loaded(__FILE__)
  end
end
