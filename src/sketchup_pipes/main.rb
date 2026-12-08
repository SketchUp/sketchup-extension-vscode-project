# Licensed under MIT; see LICENSE.md.

require 'sketchup.rb'
Sketchup.require('sketchup_pipes/spec')
Sketchup.require('sketchup_pipes/geometry')
Sketchup.require('sketchup_pipes/snap_index')
Sketchup.require('sketchup_pipes/pipe_tool')

module SketchupPipes
  module Main
    PROMPTS = [
      'Material / system',
      'Nominal size / designation',
      'Standard reference (use User-defined / unverified if unknown)',
      'Outside diameter',
      'Wall thickness'
    ].freeze

    module_function

    # Prompts for user-defined pipe properties.
    #
    # @return [PipeSpec, nil] The selected properties, or nil when canceled/invalid.
    def prompt_spec
      defaults = ['Steel', 'User-defined', 'User-defined / unverified', '', '']
      values = UI.inputbox(PROMPTS, defaults, 'SketchUp Pipes - User-defined dimensions')
      return unless values

      PipeSpec.new(values[0], values[1], values[2], values[3], values[4])
    rescue ArgumentError => error
      UI.messagebox(error.message)
      nil
    end

    def start_pipe_tool
      spec = prompt_spec
      Sketchup.active_model.select_tool(PipeTool.new(spec)) if spec
    end

    def start_elbow_tool
      spec = prompt_spec
      return unless spec

      values = UI.inputbox(['90-degree elbow centerline bend radius'], [''], 'Elbow dimensions')
      return unless values

      bend_radius = values.first.to_s.to_l
      unless bend_radius.to_f > spec.outer_diameter / 2.0
        UI.messagebox('Bend radius must be greater than the pipe outside radius.')
        return
      end

      Sketchup.active_model.select_tool(ElbowPlacementTool.new(spec, bend_radius))
    end

    def show_bom
      rows = Sketchup.active_model.entities.grep(Sketchup::Group).filter_map do |group|
        next unless group.get_attribute(Geometry::DICTIONARY, 'part_type')

        [
          group.get_attribute(Geometry::DICTIONARY, 'part_type'),
          group.get_attribute(Geometry::DICTIONARY, 'material'),
          group.get_attribute(Geometry::DICTIONARY, 'designation'),
          group.get_attribute(Geometry::DICTIONARY, 'standard_reference'),
          group.get_attribute(Geometry::DICTIONARY, 'centerline_length')
        ]
      end
      if rows.empty?
        UI.messagebox('No SketchUp Pipes parts are present in the model.')
        return
      end

      summary = rows.group_by { |row| row[0..3] }.map do |details, parts|
        type, material, designation, standard = details
        total_length = parts.sum { |part| part[4] }
        "#{type} | #{material} | #{designation} | #{standard}\n" \
          "  Qty: #{parts.length}; centerline length: #{Length.new(total_length)}"
      end
      UI.messagebox("SketchUp Pipes - Bill of Materials\n\n#{summary.join("\n\n")}")
    end

    unless file_loaded?(__FILE__)
      menu = UI.menu('Extensions').add_submenu('SketchUp Pipes')
      menu.add_item('Create Pipe') { start_pipe_tool }
      menu.add_item('Create 90-Degree Elbow') { start_elbow_tool }
      menu.add_item('Show Bill of Materials') { show_bom }
      file_loaded(__FILE__)
    end
  end
end
